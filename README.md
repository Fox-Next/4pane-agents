# 4pane-agents

[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](./LICENSE)
[![Free & Open Source](https://img.shields.io/badge/Price-100%25%20Free-brightgreen.svg)](#license)
[![Brand](https://img.shields.io/badge/Fox%20Next-foxnext.net-blue.svg)](https://foxnext.net)

> **Another free service from Fox Next** — [foxnext.net](https://foxnext.net) | [foxnext.online](https://foxnext.online)  
> Designed by **Amir Najafzadeh**

---

## What Is `4pane-agents`?

`4pane-agents` is a free, open-source **AI Agent Skill** that turns any project inside VS Code-based editors into a **5-pane multi-agent workspace**:

- **1 Main Coordinator Chat (Left Pane):** You give your request to a single main AI agent.
- **4 Live Specialist Panes (Inside VS Code Editor Area):** The Coordinator automatically analyzes your request, routes each subtask to the right specialist based on capability, and streams live status (`IDLE`, `WORKING`, `DONE`, `ERROR`), active task, and timestamped progress logs directly into each specialist's dedicated PowerShell pane inside VS Code.

### Why Use It?
- **Single Point of Control:** Talk to one Coordinator instead of manually managing 5 separate chats.
- **Capability-Based Routing:** Architecture, Frontend, Backend, and QA work are automatically routed to dedicated specialists.
- **Per-Agent Model Optimization:** Assign heavier reasoning models (`pro`) to Architecture & Backend, balanced models (`inherit`) to Frontend, and fast lightweight models (`flash` / `flash_lite`) to QA — or pin exact model names in `/swarm` mode.
- **100% Inside Your Editor:** Automatically configures `.vscode/settings.json` and `.vscode/tasks.json` so all 4 panes open inside VS Code's Editor Area (`Ctrl+Shift+B` or automatic on folder open) — no external popup windows, and safe for folder paths containing spaces.
- **Portable Across Any Project:** Install once globally in `~/.agents/skills/4pane-agents`, then bootstrap any project with a single prompt or command without overwriting existing project rules or tasks.

---

## How It Works (Workflow Diagram)

```mermaid
flowchart TD
    U["User Prompt (Single Input)"] --> C["Main Coordinator Agent (Left Chat Pane)"]
    C --> R{"Analyze & Route by Capability"}

    R -->|"Planning & Design"| A1["Agent 1: Architect (pro)"]
    R -->|"UI / CSS / Components"| A2["Agent 2: Frontend (inherit)"]
    R -->|"APIs / Logic / DB"| A3["Agent 3: Backend (pro)"]
    R -->|"Tests / Build / Audit"| A4["Agent 4: QA & Verifier (flash)"]

    A1 -->|"log-pane.ps1"| P1["VS Code Editor Pane 1 (Live Status & Logs)"]
    A2 -->|"log-pane.ps1"| P2["VS Code Editor Pane 2 (Live Status & Logs)"]
    A3 -->|"log-pane.ps1"| P3["VS Code Editor Pane 3 (Live Status & Logs)"]
    A4 -->|"log-pane.ps1"| P4["VS Code Editor Pane 4 (Live Status & Logs)"]

    A1 --> S["Coordinator Consolidates Final Result"]
    A2 --> S
    A3 --> S
    A4 --> S
    S --> U2["Unified Report Delivered to User"]
```

---

## Platform & Editor Compatibility

Use the table below to see which IDEs, extensions, and AI coding tools work best with `4pane-agents`:

| Program / Environment | Skill & Rules (`SKILL.md` / `AGENTS.md`) | 4 In-Editor Panes (`tasks.json` + `Ctrl+Shift+B`) | Auto-Discovery of 4 Subagents (`.agents/agents/*.md`) | Recommended Use Case |
| :--- | :---: | :---: | :---: | :--- |
| **VS Code + Antigravity Extension** | Full | Full | Full | **Best experience** — full native subagents + 4 live panes inside VS Code |
| **Antigravity IDE** | Full | Full | Full | **Best experience** — VS Code-based IDE with native subagent & `/swarm` support |
| **Cursor** | Full | Full | Partial* | Great for 4 live in-editor panes + `AGENTS.md` routing using Cursor's own agent engine |
| **Windsurf** | Full | Full | Partial* | Great for 4 live in-editor panes + `AGENTS.md` routing |
| **Antigravity 2.0 (Desktop App)** | Full | Not Applicable** | Full | Native subagents & Swarm UI work out of the box |
| **Codex / Claude Code / CLI Agents** | Full | Via VS Code Terminal | Partial* | Reads `.agents/skills` & `AGENTS.md` and logs to panes via `log-pane.ps1` |

> \* **Note on Subagent YAML:** `.agents/agents/*.md` uses Antigravity's native subagent schema. Non-Antigravity agents (Cursor, Windsurf, Codex, Claude Code) still follow `SKILL.md`, `AGENTS.md`, and `log-pane.ps1` / `watch.ps1`, while delegating through their own built-in subagent mechanisms.  
> \*\* **Note on Desktop / CLI Tools:** `.vscode/tasks.json` is specific to VS Code-based editors.

---

## The 4 Specialist Panes

| Pane | Subagent Name | Default Model Tier | Specialty & Responsibilities |
| :--- | :--- | :---: | :--- |
| **Pane 1** | `agent-1-architect` | `pro` | Requirements analysis, codebase inspection, architecture, technical planning (read-only) |
| **Pane 2** | `agent-2-frontend` | `inherit` | UI/UX, HTML, CSS, Tailwind, JavaScript/TypeScript, React/Vue components |
| **Pane 3** | `agent-3-backend` | `pro` | Backend services, APIs, database logic, automation scripts, core business logic |
| **Pane 4** | `agent-4-qa` | `flash` | Unit/integration testing, build verification, debugging, final quality checks |

> **Need exact model pinning?** When using Antigravity's `/swarm` mode, you can pin each worker to an exact model name available in your account while keeping all 4 live panes updated via `log-pane.ps1`.

---

## Quick Start

### 1. Install Globally (Once on Your Machine)

Clone this repository into your global `.agents/skills/` folder on Windows (PowerShell):

```powershell
git clone https://github.com/Fox-Next/4pane-agents.git "$env:USERPROFILE\.agents\skills\4pane-agents"
```

### 2. Activate in Any Project

Either ask your AI agent in chat:

```text
Set up 4pane-agents in this project and complete this task: <your task>
```

Or run the setup script directly in your project root (with optional custom model tiers):

```powershell
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\.agents\skills\4pane-agents\scripts\setup-4pane.ps1" -TargetDir "." -Model1 pro -Model2 inherit -Model3 pro -Model4 flash
```

### 3. Open All 4 Connected Panes Inside VS Code

- **Immediately:** Press **`Ctrl+Shift+B`** inside VS Code (runs the default build task `Open 4 Agent Panes`) — all 4 live PowerShell panes open directly inside the Editor Area.
- **Automatically on every project open:** Press `Ctrl+Shift+P` -> **`Tasks: Manage Automatic Tasks`** -> **`Allow Automatic Tasks`**. From then on, opening the folder automatically launches and connects all 4 panes.

---

## Repository Structure

```text
4pane-agents/
├── SKILL.md                  # Global AI Agent Skill definition & orchestration protocol
├── scripts/
│   └── setup-4pane.ps1       # One-command project bootstrapper (agents, watchers, VS Code tasks)
├── README.md                 # Documentation, compatibility matrix, and workflow diagram
└── LICENSE                   # MIT License (100% Free & Open Source)
```

---

## License

This project is **100% free and open source**, licensed under the [MIT License](./LICENSE).

---

## Credits

- **Designer & Creator:** Amir Najafzadeh
- **Brand:** **Fox Next** — *Another free service from Fox Next*
- **Websites:** [https://foxnext.net](https://foxnext.net) | [https://foxnext.online](https://foxnext.online)
