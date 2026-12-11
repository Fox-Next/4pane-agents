---
name: 4pane-agents
description: Sets up and orchestrates a 5-pane multi-agent workflow (1 main Coordinator chat + 4 live PowerShell specialist panes inside VS Code-based editors) in any project. Use when the user asks to set up 4pane-agents, 5 panes, or 4 specialist agents (Architect, Frontend, Backend, QA) controlled live from a main coordinator agent.
---

# 4pane-agents — Multi-Agent 4-Pane Live Orchestrator

> Another free open-source tool from **Fox Next** ([foxnext.net](https://foxnext.net) | [foxnext.online](https://foxnext.online)) — Designed by **Amir Najafzadeh**.

`4pane-agents` turns **any project** in VS Code-based editors (VS Code, Antigravity IDE, Cursor, Windsurf) into a **5-pane multi-agent workspace** (all panes **inside the editor**, never external windows):
- **Pane 0 (Main Chat)**: Main Coordinator Agent (analyzes requests, routes subtasks by capability, consolidates results).
- **Pane 1 (`agent-1-architect`)**: Architect & Researcher (read-only analysis, design, planning).
- **Pane 2 (`agent-2-frontend`)**: Frontend & UI Engineer (HTML, CSS, Tailwind, JS/TS, React/Vue, UI/UX).
- **Pane 3 (`agent-3-backend`)**: Backend & Logic Engineer (APIs, server code, databases, scripts, business logic).
- **Pane 4 (`agent-4-qa`)**: QA & Verification Engineer (tests, builds, debugging, quality verification).

---

## Step 1: Auto-Bootstrap the Current Project (Inside Editor Only)

Run the bundled setup script in the current workspace root:

```powershell
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\.agents\skills\4pane-agents\scripts\setup-4pane.ps1" -TargetDir "."
```

Optional model tier flags (defaults: `-Model1 pro -Model2 inherit -Model3 pro -Model4 flash`):
- Valid tier values: `pro`, `inherit`, `flash`, `flash_lite`.

What this does **automatically**:
1. Creates `.agents/watch.ps1` and `.agents/log-pane.ps1`.
2. Creates `.agents/agents/agent-1-architect.md` through `agent-4-qa.md`.
3. Initializes `.agents/live/pane-1..4.{json,log}` to `IDLE`.
4. Safely merges `.vscode/settings.json` with `"terminal.integrated.defaultLocation": "editor"` so all 4 PowerShell panes open **inside the Editor Area** right next to the chat sidebar.
5. Safely merges `.vscode/tasks.json` with a parallel `"Open 4 Agent Panes"` task (`type: "process"`, safe for folder paths containing spaces, `runOn: "folderOpen"`, and default build task `Ctrl+Shift+B`).
6. Safely appends the 4-pane coordinator protocol to `AGENTS.md` without overwriting existing project rules.
7. Does **NOT** launch any external Windows Terminal window.

After running the script, instruct the user:
- Press **`Ctrl+Shift+B`** inside VS Code right now to open all 4 connected PowerShell panes inside the Editor Area immediately.
- Once **"Allow Automatic Tasks"** (`task.allowAutomaticTasks: "on"`) is enabled in VS Code, all 4 panes open **automatically** every time the project folder is opened.

---

## Step 2: Route & Execute Tasks Live

Whenever the user assigns a task:

1. **Analyze & Route by Capability**: Choose only the specialist agents needed for the task (1 to 4 agents).
2. **Choose Execution Mode**:
   - **Standard Subagents** (`invoke_subagent`): Use `agent-1-architect`, `agent-2-frontend`, `agent-3-backend`, `agent-4-qa`. Models follow each `.md` file's tier (`pro` / `inherit` / `flash` / `flash_lite`) unless overridden.
   - **Exact Model Pinning (`/swarm`)**: If the user explicitly invoked `/swarm` and requested exact model names, pin each worker to the requested model and instruct each worker to report to its corresponding pane via `log-pane.ps1`.
3. **Signal Panes Before Dispatch**: Before invoking each specialist, set its pane to `WORKING`:
   ```powershell
   powershell -ExecutionPolicy Bypass -File ".\.agents\log-pane.ps1" -Pane <1|2|3|4> -Status WORKING -Task "<short task title>" -Message "Assigned by Coordinator" -Reset
   ```
4. **Dispatch in Parallel**: Launch independent specialists in parallel and instruct each to log progress and final `DONE` (or `ERROR`) status via `.\.agents\log-pane.ps1`.
5. **Confirm Final Pane State & Summarize**: After all specialists finish, ensure every dispatched pane shows `DONE` (or `ERROR`) with a concise summary, then deliver the unified final report to the user.
