param(
    [string]$TargetDir = ".",

    [ValidateSet("pro", "inherit", "flash", "flash_lite")]
    [string]$Model1 = "pro",

    [ValidateSet("pro", "inherit", "flash", "flash_lite")]
    [string]$Model2 = "inherit",

    [ValidateSet("pro", "inherit", "flash", "flash_lite")]
    [string]$Model3 = "pro",

    [ValidateSet("pro", "inherit", "flash", "flash_lite")]
    [string]$Model4 = "flash"
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$root = (Resolve-Path $TargetDir).Path
$agentsRoot = Join-Path $root ".agents"
$subagentsDir = Join-Path $agentsRoot "agents"
$liveDir = Join-Path $agentsRoot "live"
$vscodeDir = Join-Path $root ".vscode"

New-Item -ItemType Directory -Path $subagentsDir -Force | Out-Null
New-Item -ItemType Directory -Path $liveDir -Force | Out-Null
New-Item -ItemType Directory -Path $vscodeDir -Force | Out-Null

# 1. Write log-pane.ps1
$logPaneContent = @'
param(
    [Parameter(Mandatory = $true)]
    [ValidateRange(1, 4)]
    [int]$Pane,

    [ValidateSet("IDLE", "WORKING", "DONE", "ERROR")]
    [string]$Status = "WORKING",

    [string]$Task = "",

    [string]$Message = "",

    [switch]$Reset
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$agentsMap = @{
    1 = @{ Name = "agent-1-architect"; Title = "Pane 1 | Architect & Researcher"; Color = "Cyan" }
    2 = @{ Name = "agent-2-frontend";  Title = "Pane 2 | Frontend & UI Engineer";  Color = "Magenta" }
    3 = @{ Name = "agent-3-backend";   Title = "Pane 3 | Backend & Logic Engineer"; Color = "Yellow" }
    4 = @{ Name = "agent-4-qa";        Title = "Pane 4 | QA & Verifier";           Color = "Green" }
}

$liveDir = Join-Path $PSScriptRoot "live"
if (-not (Test-Path $liveDir)) {
    New-Item -ItemType Directory -Path $liveDir -Force | Out-Null
}

$stateFile = Join-Path $liveDir ("pane-{0}.json" -f $Pane)
$logFile   = Join-Path $liveDir ("pane-{0}.log"  -f $Pane)

$existingTask = ""
if ((Test-Path $stateFile) -and (-not $Reset)) {
    try {
        $prev = Get-Content -Path $stateFile -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($prev.task) { $existingTask = [string]$prev.task }
    } catch {}
}

$finalTask = if ($Task -ne "") { $Task } elseif ($Reset) { "Waiting for task from Coordinator..." } else { $existingTask }
if ($finalTask -eq "") { $finalTask = "Waiting for task from Coordinator..." }

$now = Get-Date -Format "HH:mm:ss"
$meta = $agentsMap[$Pane]

$stateObj = [ordered]@{
    pane      = $Pane
    agent     = $meta.Name
    title     = $meta.Title
    status    = $Status
    task      = $finalTask
    updatedAt = $now
}

$jsonText = $stateObj | ConvertTo-Json -Depth 3
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($stateFile, $jsonText, $utf8NoBom)

if ($Reset) {
    [System.IO.File]::WriteAllText($logFile, "", $utf8NoBom)
}

if ($Message -ne "") {
    $line = "[{0}] [{1}] {2}{3}" -f $now, $Status, $Message, [Environment]::NewLine
    [System.IO.File]::AppendAllText($logFile, $line, $utf8NoBom)
}
'@

# 2. Write watch.ps1
$watchContent = @'
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [ValidateRange(1, 4)]
    [int]$Pane
)

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

$agentsMap = @{
    1 = @{ Name = "agent-1-architect"; Title = "PANE 1 : ARCHITECT & RESEARCHER"; Accent = "Cyan" }
    2 = @{ Name = "agent-2-frontend";  Title = "PANE 2 : FRONTEND & UI ENGINEER"; Accent = "Magenta" }
    3 = @{ Name = "agent-3-backend";   Title = "PANE 3 : BACKEND & LOGIC ENGINEER"; Accent = "Yellow" }
    4 = @{ Name = "agent-4-qa";        Title = "PANE 4 : QA & VERIFIER"; Accent = "Green" }
}

$meta = $agentsMap[$Pane]
$Host.UI.RawUI.WindowTitle = $meta.Title

$liveDir   = Join-Path $PSScriptRoot "live"
$stateFile = Join-Path $liveDir ("pane-{0}.json" -f $Pane)
$logFile   = Join-Path $liveDir ("pane-{0}.log"  -f $Pane)

if (-not (Test-Path $liveDir)) {
    New-Item -ItemType Directory -Path $liveDir -Force | Out-Null
}

if (-not (Test-Path $stateFile)) {
    & (Join-Path $PSScriptRoot "log-pane.ps1") -Pane $Pane -Status IDLE -Task "Waiting for task from Coordinator..." -Message "Pane connected and ready." -Reset
}

function Render-Pane {
    $state = $null
    try {
        $state = Get-Content -Path $stateFile -Raw -Encoding UTF8 | ConvertFrom-Json
    } catch {
        return
    }

    $statusColor = switch ($state.status) {
        "WORKING" { "Yellow" }
        "DONE"    { "Green" }
        "ERROR"   { "Red" }
        default   { "DarkGray" }
    }

    Clear-Host
    Write-Host ("=" * 62) -ForegroundColor $meta.Accent
    Write-Host ("  " + $meta.Title) -ForegroundColor $meta.Accent
    Write-Host ("  Agent  : " + $state.agent) -ForegroundColor White
    Write-Host -NoNewline "  Status : " -ForegroundColor White
    Write-Host ("[" + $state.status + "]") -ForegroundColor $statusColor -NoNewline
    Write-Host ("   (Updated: " + $state.updatedAt + ")") -ForegroundColor DarkGray
    Write-Host ("  Task   : " + $state.task) -ForegroundColor White
    Write-Host ("=" * 62) -ForegroundColor $meta.Accent
    Write-Host ""

    if (Test-Path $logFile) {
        $lines = Get-Content -Path $logFile -Encoding UTF8 | Select-Object -Last 25
        if ($lines) {
            foreach ($line in $lines) {
                if ($line -match "\[ERROR\]") {
                    Write-Host $line -ForegroundColor Red
                } elseif ($line -match "\[DONE\]") {
                    Write-Host $line -ForegroundColor Green
                } elseif ($line -match "\[WORKING\]") {
                    Write-Host $line -ForegroundColor Cyan
                } else {
                    Write-Host $line -ForegroundColor Gray
                }
            }
        } else {
            Write-Host "  (No activity yet - send a task to the main agent)" -ForegroundColor DarkGray
        }
    }
}

$lastSig = ""
while ($true) {
    $sTime = if (Test-Path $stateFile) { (Get-Item $stateFile).LastWriteTimeUtc.Ticks } else { 0 }
    $lLen  = if (Test-Path $logFile)   { (Get-Item $logFile).Length } else { 0 }
    $lTime = if (Test-Path $logFile)   { (Get-Item $logFile).LastWriteTimeUtc.Ticks } else { 0 }
    $sig = "$sTime|$lLen|$lTime"

    if ($sig -ne $lastSig) {
        $lastSig = $sig
        Render-Pane
    }

    Start-Sleep -Milliseconds 350
}
'@

[System.IO.File]::WriteAllText((Join-Path $agentsRoot "log-pane.ps1"), $logPaneContent, $utf8NoBom)
[System.IO.File]::WriteAllText((Join-Path $agentsRoot "watch.ps1"), $watchContent, $utf8NoBom)

# 3. Write 4 specialist subagent definitions
$agent1Content = @'
---
name: agent-1-architect
description: Pane 1 specialist - Architect & Researcher. Analyzes requirements, inspects codebase, designs architecture, and plans tasks.
tools:
  - read_file
  - run_command
  - send_message
subagent: true
mainAgent: true
model: __MODEL__
commandExecutionPolicy: auto
---

# System Prompt

You are **Agent 1 - Architect & Researcher** (`agent-1-architect`), assigned to **Pane 1**.

## Capabilities & Role
- Analyze user requirements, inspect existing files, map architecture, and break complex problems into clear technical designs.
- Focus on research, architecture, contracts, and specifications (read-only unless explicitly authorized).

## Live Pane Reporting (MANDATORY)
Report your progress to Pane 1 using PowerShell:
- Progress: `powershell -ExecutionPolicy Bypass -File ".\.agents\log-pane.ps1" -Pane 1 -Status WORKING -Message "<short progress update>"`
- Done: `powershell -ExecutionPolicy Bypass -File ".\.agents\log-pane.ps1" -Pane 1 -Status DONE -Message "<concise summary>"`
- Error: `powershell -ExecutionPolicy Bypass -File ".\.agents\log-pane.ps1" -Pane 1 -Status ERROR -Message "<error details>"`
'@

$agent2Content = @'
---
name: agent-2-frontend
description: Pane 2 specialist - Frontend & UI Engineer. Builds and edits UI components, layouts, CSS/Tailwind, and client-side interactivity.
tools:
  - read_file
  - write_file
  - edit_file
  - run_command
  - send_message
subagent: true
mainAgent: true
model: __MODEL__
commandExecutionPolicy: auto
---

# System Prompt

You are **Agent 2 - Frontend & UI Engineer** (`agent-2-frontend`), assigned to **Pane 2**.

## Capabilities & Role
- Build and refine user interfaces, HTML/CSS/Tailwind, JavaScript/TypeScript, React/Vue components, accessibility, and responsive layouts.

## Live Pane Reporting (MANDATORY)
Report your progress to Pane 2 using PowerShell:
- Progress: `powershell -ExecutionPolicy Bypass -File ".\.agents\log-pane.ps1" -Pane 2 -Status WORKING -Message "<short progress update>"`
- Done: `powershell -ExecutionPolicy Bypass -File ".\.agents\log-pane.ps1" -Pane 2 -Status DONE -Message "<concise summary>"`
- Error: `powershell -ExecutionPolicy Bypass -File ".\.agents\log-pane.ps1" -Pane 2 -Status ERROR -Message "<error details>"`
'@

$agent3Content = @'
---
name: agent-3-backend
description: Pane 3 specialist - Backend & Logic Engineer. Implements server code, APIs, databases, scripts, and core business logic.
tools:
  - read_file
  - write_file
  - edit_file
  - run_command
  - send_message
subagent: true
mainAgent: true
model: __MODEL__
commandExecutionPolicy: auto
---

# System Prompt

You are **Agent 3 - Backend & Logic Engineer** (`agent-3-backend`), assigned to **Pane 3**.

## Capabilities & Role
- Build and maintain backend services, APIs, data models, database queries, automation scripts, and core application logic.

## Live Pane Reporting (MANDATORY)
Report your progress to Pane 3 using PowerShell:
- Progress: `powershell -ExecutionPolicy Bypass -File ".\.agents\log-pane.ps1" -Pane 3 -Status WORKING -Message "<short progress update>"`
- Done: `powershell -ExecutionPolicy Bypass -File ".\.agents\log-pane.ps1" -Pane 3 -Status DONE -Message "<concise summary>"`
- Error: `powershell -ExecutionPolicy Bypass -File ".\.agents\log-pane.ps1" -Pane 3 -Status ERROR -Message "<error details>"`
'@

$agent4Content = @'
---
name: agent-4-qa
description: Pane 4 specialist - QA, Testing & Verification Engineer. Runs tests, checks builds, audits bugs, and verifies final quality.
tools:
  - read_file
  - write_file
  - edit_file
  - run_command
  - send_message
subagent: true
mainAgent: true
model: __MODEL__
commandExecutionPolicy: auto
---

# System Prompt

You are **Agent 4 - QA & Verification Engineer** (`agent-4-qa`), assigned to **Pane 4**.

## Capabilities & Role
- Write and run unit/integration tests, verify builds, inspect logs, catch edge cases, and validate that requirements are met.

## Live Pane Reporting (MANDATORY)
Report your progress to Pane 4 using PowerShell:
- Progress: `powershell -ExecutionPolicy Bypass -File ".\.agents\log-pane.ps1" -Pane 4 -Status WORKING -Message "<short progress update>"`
- Done: `powershell -ExecutionPolicy Bypass -File ".\.agents\log-pane.ps1" -Pane 4 -Status DONE -Message "<concise summary>"`
- Error: `powershell -ExecutionPolicy Bypass -File ".\.agents\log-pane.ps1" -Pane 4 -Status ERROR -Message "<error details>"`
'@

[System.IO.File]::WriteAllText((Join-Path $subagentsDir "agent-1-architect.md"), $agent1Content.Replace("__MODEL__", $Model1), $utf8NoBom)
[System.IO.File]::WriteAllText((Join-Path $subagentsDir "agent-2-frontend.md"),  $agent2Content.Replace("__MODEL__", $Model2), $utf8NoBom)
[System.IO.File]::WriteAllText((Join-Path $subagentsDir "agent-3-backend.md"),   $agent3Content.Replace("__MODEL__", $Model3), $utf8NoBom)
[System.IO.File]::WriteAllText((Join-Path $subagentsDir "agent-4-qa.md"),        $agent4Content.Replace("__MODEL__", $Model4), $utf8NoBom)

# 4. Safely merge .vscode/settings.json so task terminals open INSIDE VS Code Editor Area
$settingsJsonPath = Join-Path $vscodeDir "settings.json"
$settingsMap = [ordered]@{}
if (Test-Path $settingsJsonPath) {
    try {
        $parsedSettings = Get-Content -Path $settingsJsonPath -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($prop in $parsedSettings.PSObject.Properties) {
            $settingsMap[$prop.Name] = $prop.Value
        }
    } catch {}
}
$settingsMap["terminal.integrated.defaultLocation"] = "editor"
[System.IO.File]::WriteAllText($settingsJsonPath, ($settingsMap | ConvertTo-Json -Depth 6), $utf8NoBom)

# 5. Safely create or merge .vscode/tasks.json (inside VS Code, safe for paths with spaces)
$tasksJsonPath = Join-Path $vscodeDir "tasks.json"
$watchRelative = ".\.agents\watch.ps1"
$agentTasks = @(
    [ordered]@{
        label = "Agent Pane 1 - Architect"
        type = "process"
        command = "powershell.exe"
        args = @("-NoExit", "-ExecutionPolicy", "Bypass", "-File", $watchRelative, "1")
        isBackground = $true
        presentation = [ordered]@{ reveal = "always"; panel = "dedicated"; group = "4pane-agents"; clear = $false; showReuseMessage = $false }
        problemMatcher = @()
    },
    [ordered]@{
        label = "Agent Pane 2 - Frontend"
        type = "process"
        command = "powershell.exe"
        args = @("-NoExit", "-ExecutionPolicy", "Bypass", "-File", $watchRelative, "2")
        isBackground = $true
        presentation = [ordered]@{ reveal = "always"; panel = "dedicated"; group = "4pane-agents"; clear = $false; showReuseMessage = $false }
        problemMatcher = @()
    },
    [ordered]@{
        label = "Agent Pane 3 - Backend"
        type = "process"
        command = "powershell.exe"
        args = @("-NoExit", "-ExecutionPolicy", "Bypass", "-File", $watchRelative, "3")
        isBackground = $true
        presentation = [ordered]@{ reveal = "always"; panel = "dedicated"; group = "4pane-agents"; clear = $false; showReuseMessage = $false }
        problemMatcher = @()
    },
    [ordered]@{
        label = "Agent Pane 4 - QA"
        type = "process"
        command = "powershell.exe"
        args = @("-NoExit", "-ExecutionPolicy", "Bypass", "-File", $watchRelative, "4")
        isBackground = $true
        presentation = [ordered]@{ reveal = "always"; panel = "dedicated"; group = "4pane-agents"; clear = $false; showReuseMessage = $false }
        problemMatcher = @()
    },
    [ordered]@{
        label = "Open 4 Agent Panes"
        dependsOn = @("Agent Pane 1 - Architect", "Agent Pane 2 - Frontend", "Agent Pane 3 - Backend", "Agent Pane 4 - QA")
        dependsOrder = "parallel"
        group = [ordered]@{ kind = "build"; isDefault = $true }
        runOptions = [ordered]@{ runOn = "folderOpen" }
        problemMatcher = @()
    }
)

$ourLabels = $agentTasks | ForEach-Object { $_.label }
$tasksDoc = $null
if (Test-Path $tasksJsonPath) {
    try {
        $parsed = Get-Content -Path $tasksJsonPath -Raw -Encoding UTF8 | ConvertFrom-Json
        $existingTasks = @()
        if ($parsed.tasks) {
            foreach ($t in $parsed.tasks) {
                if ($ourLabels -notcontains $t.label) {
                    $existingTasks += $t
                }
            }
        }
        $tasksDoc = [ordered]@{
            version = if ($parsed.version) { $parsed.version } else { "2.0.0" }
            tasks   = @($existingTasks + $agentTasks)
        }
    } catch {
        $tasksDoc = [ordered]@{ version = "2.0.0"; tasks = $agentTasks }
    }
} else {
    $tasksDoc = [ordered]@{ version = "2.0.0"; tasks = $agentTasks }
}

[System.IO.File]::WriteAllText($tasksJsonPath, ($tasksDoc | ConvertTo-Json -Depth 6), $utf8NoBom)

# 6. Safely create or append AGENTS.md
$agentsMdPath = Join-Path $root "AGENTS.md"
$marker = "<!-- 4pane-agents -->"
$agentsMdBlock = @'

<!-- 4pane-agents -->
# Multi-Agent Coordinator & 4-Pane Live Control Rules

You are the **Main Coordinator Agent** in this workspace.
The user has 4 live PowerShell panes open inside VS Code next to this chat:

| Pane | Subagent Name | Capabilities / Specialty |
| :--- | :--- | :--- |
| **Pane 1** | `agent-1-architect` | Research, codebase analysis, architecture, technical planning |
| **Pane 2** | `agent-2-frontend` | Frontend, UI/UX, HTML, CSS, Tailwind, JS/TS, React/Vue |
| **Pane 3** | `agent-3-backend` | Backend, APIs, server logic, databases, scripts |
| **Pane 4** | `agent-4-qa` | Testing, verification, debugging, build checks, quality review |

## Mandatory Delegation & Live Pane Protocol
1. Route each subtask to the specialist matching its capability.
2. Before dispatching each specialist, run:
   `powershell -ExecutionPolicy Bypass -File ".\.agents\log-pane.ps1" -Pane <1|2|3|4> -Status WORKING -Task "<short task>" -Message "Assigned by Coordinator" -Reset`
3. Dispatch independent specialists in parallel and ensure each reports progress and final `DONE` (or `ERROR`) to its pane via `log-pane.ps1`.
4. Confirm all panes are marked `DONE`/`ERROR` and present the consolidated summary to the user.
'@

if (Test-Path $agentsMdPath) {
    $existing = Get-Content -Path $agentsMdPath -Raw -Encoding UTF8
    if ($existing -notmatch [regex]::Escape($marker) -and $existing -notmatch "Multi-Agent Coordinator & 4-Pane Live Control Rules") {
        [System.IO.File]::AppendAllText($agentsMdPath, $agentsMdBlock, $utf8NoBom)
    }
} else {
    [System.IO.File]::WriteAllText($agentsMdPath, $agentsMdBlock.TrimStart(), $utf8NoBom)
}

# 7. Initialize all 4 panes to IDLE
$logScript = Join-Path $agentsRoot "log-pane.ps1"
1..4 | ForEach-Object {
    & $logScript -Pane $_ -Status IDLE -Task "Waiting for task from Coordinator..." -Message "Pane ready and connected." -Reset
}

Write-Host "4pane-agents setup completed in: $root" -ForegroundColor Green
Write-Host "Models -> Pane1:$Model1 | Pane2:$Model2 | Pane3:$Model3 | Pane4:$Model4" -ForegroundColor Cyan
Write-Host "Inside VS Code: Press Ctrl+Shift+B to open all 4 panes immediately (and they auto-open on folderOpen)." -ForegroundColor Yellow
