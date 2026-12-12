#!/usr/bin/env node
'use strict';

/**
 * hook-recorder_v3.js (Agent Pulse v1.6)
 * Multi-session passive Antigravity lifecycle hook recorder.
 * - Uses Stop.fullyIdle to distinguish "background tasks still running" from true completion.
 * - Uses Stop.terminationReason to show USER_CANCELED / ERROR cleanly.
 */

const fs = require('fs');
const os = require('os');
const path = require('path');

const STATE_DIR = path.join(os.homedir(), '.gemini', 'config', 'plugins', 'antigravity-status-pill');
const STATE_FILE = path.join(STATE_DIR, 'state.json');

const MAX_SESSIONS = 8;
const ACTIVE_TTL_MS = 10 * 60 * 1000;
const BG_TTL_MS = 20 * 60 * 1000;
const DONE_TTL_MS = 5 * 60 * 1000;

const TOOL_LABELS = {
  read_file: '读取文件',
  write_file: '写入文件',
  edit_file: '编辑文件',
  run_command: '执行命令',
  search_web: '网页搜索',
  search_marketplace: '检索插件市场',
  invoke_subagent: '调度子智能体',
  manage_subagents: '管理子智能体',
  manage_task: '检查后台任务',
  ask_question: '等待你的确认',
  update_focus: '更新进度',
  update_steps: '更新步骤清单',
  run_workflow: '运行工作流',
  list_plugin_accounts: '检查账号状态',
};

function friendlyToolName(name) {
  if (!name || typeof name !== 'string') return '工具调用';
  const key = name.trim();
  if (TOOL_LABELS[key]) return TOOL_LABELS[key];
  if (key.startsWith('browser')) return '浏览器操作';
  return key.length > 14 ? key.slice(0, 14) + '…' : key;
}

function truncateText(text, maxLen) {
  if (!text || typeof text !== 'string') return '';
  const cleaned = text.replace(/\s+/g, ' ').trim();
  if (!cleaned) return '';
  const chars = Array.from(cleaned);
  return chars.length > maxLen ? chars.slice(0, maxLen).join('') + '…' : cleaned;
}

function extractWorkspaceName(payload) {
  let rawPath = '';
  if (Array.isArray(payload.workspacePaths) && payload.workspacePaths.length > 0) {
    rawPath = String(payload.workspacePaths[0] || '');
  } else if (payload.cwd) {
    rawPath = String(payload.cwd || '');
  }
  if (!rawPath) return '';
  const normalized = rawPath.replace(/[\\/]+$/, '');
  const base = path.basename(normalized);
  return truncateText(base, 12);
}

function readStateDoc() {
  try {
    if (fs.existsSync(STATE_FILE)) {
      const parsed = JSON.parse(fs.readFileSync(STATE_FILE, 'utf8'));
      if (parsed && parsed.version === 2 && parsed.sessions && typeof parsed.sessions === 'object') {
        return parsed;
      }
    }
  } catch (_) {}
  return { version: 2, updatedAtMs: 0, sessions: {} };
}

function writeStateAtomic(doc) {
  try {
    fs.mkdirSync(STATE_DIR, { recursive: true });
    const tmpFile = `${STATE_FILE}.${process.pid}.${Math.random().toString(16).slice(2, 6)}.tmp`;
    fs.writeFileSync(tmpFile, JSON.stringify(doc, null, 2), 'utf8');
    fs.renameSync(tmpFile, STATE_FILE);
  } catch (_) {
    try {
      fs.writeFileSync(STATE_FILE, JSON.stringify(doc, null, 2), 'utf8');
    } catch (_) {}
  }
}

function readStdin(timeoutMs = 1500) {
  return new Promise((resolve) => {
    let data = '';
    let done = false;
    const finish = () => {
      if (done) return;
      done = true;
      resolve(data);
    };
    const timer = setTimeout(finish, timeoutMs);
    process.stdin.setEncoding('utf8');
    process.stdin.on('data', (chunk) => {
      data += chunk;
    });
    process.stdin.on('end', () => {
      clearTimeout(timer);
      finish();
    });
    process.stdin.on('error', () => {
      clearTimeout(timer);
      finish();
    });
  });
}

function isRunningStatus(st) {
  return st === 'thinking' || st === 'tool_done' || st === 'bg_running';
}

function pruneSessions(sessions, now) {
  const entries = Object.values(sessions).filter((s) => {
    if (!s || !s.conversationId) return false;
    const age = now - (s.updatedAtMs || 0);
    if (s.status === 'bg_running') return age <= BG_TTL_MS;
    if (s.status === 'thinking' || s.status === 'tool_done') return age <= ACTIVE_TTL_MS;
    return age <= DONE_TTL_MS;
  });

  entries.sort((a, b) => {
    const aActive = isRunningStatus(a.status) ? 1 : 0;
    const bActive = isRunningStatus(b.status) ? 1 : 0;
    if (aActive !== bActive) return bActive - aActive;
    return (b.updatedAtMs || 0) - (a.updatedAtMs || 0);
  });

  const kept = {};
  for (const s of entries.slice(0, MAX_SESSIONS)) {
    kept[s.conversationId] = s;
  }
  return kept;
}

async function main() {
  try {
    const raw = await readStdin();
    const payload = raw.trim() ? JSON.parse(raw) : {};
    const now = Date.now();
    const doc = readStateDoc();
    const event = payload.hookEventName || '';
    const convId = payload.conversationId || 'default';
    const prev = doc.sessions[convId] || {};

    const workspaceName = extractWorkspaceName(payload) || prev.workspaceName || '';
    const promptHint = truncateText(payload.lastUserInput, 9) || prev.promptHint || '';

    let turnStartMs = prev.turnStartMs || now;
    let status = prev.status || 'idle';
    let label = prev.label || '待命中';
    let round = Number.isFinite(prev.round) ? prev.round : 0;
    let lastTool = prev.lastTool || '';
    let lastDurationSec = prev.lastDurationSec || 0;

    if (event === 'PreInvocation') {
      const invNum = Number.isFinite(payload.invocationNum) ? payload.invocationNum : 0;
      const wasBg = prev.status === 'bg_running';
      if (!wasBg && (invNum === 0 || !prev.turnStartMs || !isRunningStatus(prev.status))) {
        turnStartMs = now;
      }
      round = invNum + 1;
      status = 'thinking';
      label = round > 1 ? `思考中 (第${round}轮)` : '正在思考中…';
    } else if (event === 'PostToolUse') {
      const toolName = payload.toolCall && payload.toolCall.name ? payload.toolCall.name : '';
      const friendly = friendlyToolName(toolName);
      if (!prev.turnStartMs || !isRunningStatus(prev.status)) {
        turnStartMs = now;
      }
      lastTool = friendly;
      status = 'tool_done';
      label = `刚完成：${friendly}`;
    } else if (event === 'PostInvocation') {
      if (isRunningStatus(prev.status)) {
        status = 'thinking';
        label = '整理结果中…';
      }
    } else if (event === 'Stop') {
      const elapsed = Math.max(1, Math.round((now - turnStartMs) / 1000));
      const reason = String(payload.terminationReason || '');
      if (reason === 'USER_CANCELED') {
        status = 'canceled';
        label = '已手动终止';
        lastDurationSec = elapsed;
      } else if (reason === 'ERROR') {
        status = 'error';
        label = '执行异常';
        lastDurationSec = elapsed;
      } else if (payload.fullyIdle === false) {
        status = 'bg_running';
        label = '后台任务运行中…';
      } else {
        status = 'done';
        label = '已完成';
        lastDurationSec = elapsed;
      }
    }

    doc.sessions[convId] = {
      conversationId: convId,
      workspaceName,
      promptHint,
      status,
      label,
      round,
      lastTool,
      turnStartMs,
      updatedAtMs: now,
      lastDurationSec,
      event,
    };

    doc.sessions = pruneSessions(doc.sessions, now);
    doc.updatedAtMs = now;
    doc.version = 2;

    writeStateAtomic(doc);
  } catch (_) {
    // Always fail open
  } finally {
    process.stdout.write('{}\n');
  }
}

main();
