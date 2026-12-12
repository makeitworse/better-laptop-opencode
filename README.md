# better-laptop-opencode

Copy and paste the single command below for your computer to install OpenCode along with **Ponytail**, **oc-advisor**, **RTK**, **Graphify**, **Obscura**, and **Spec Kit**:

### Mac / Linux / WSL
```bash
git clone https://github.com/makeitworse/better-laptop-opencode.git &&
cd better-laptop-opencode &&
bash setup.sh &&
opencode
```

### Windows (PowerShell)
```powershell
git clone https://github.com/makeitworse/better-laptop-opencode.git
Set-Location better-laptop-opencode
Set-ExecutionPolicy -Scope Process Bypass -Force
.\setup.ps1
opencode
```

### First-Time Setup
Once OpenCode opens:
1. Type `/connect` and press **Enter** to pick a free model (such as **OpenCode Zen**) or sign in with an existing provider.
2. Type `/ponytail` or `/speckit.specify` to verify your plugins are loaded.
