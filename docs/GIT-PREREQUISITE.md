# Git prerequisite - Windows bootstrap workstation

Git is required on the workstation running the bootstrap, including when this package is downloaded as a ZIP and when the target is Azure DevOps. The bootstrap uses Git and Terraform downloads Git-sourced child modules. Downloading the ZIP does not install Git. GitHub Desktop, GitHub CLI (gh) and Azure CLI are not substitutes for the git executable.

## Install Git before bootstrap

Use your organization's approved software installation process. If Git already
works in the bootstrap terminal, keep that installation; no reinstall is needed.
On a Windows workstation where WinGet and its public source are permitted:

```powershell
winget install --id Git.Git --exact --source winget
if ($LASTEXITCODE -ne 0) { throw "Git installation failed." }
```

Alternatively, obtain Git for Windows from https://git-scm.com/downloads/win
or your approved software portal. In the installer, select the PATH option
**Git from the command line and also from 3rd-party software** (or its current
equivalent), so both PowerShell and Terraform can find Git. If WinGet is absent
or blocked, use the approved installer process rather than bypassing controls.

## Reopen the terminal and verify

After installing Git, close and reopen PowerShell 7 and any VS Code or Windows Terminal windows used for bootstrap so they inherit the updated PATH. Run the verification commands in the same user account and terminal that will run Start-CustomerBootstrap.ps1. Expect an executable path and a version such as git version 2.x.y.windows.z. Stop if Git cannot be found or returns an error; do not start bootstrap until it works.

```powershell
Get-Command git -CommandType Application -ErrorAction Stop | Select-Object Source
git --version
if ($LASTEXITCODE -ne 0) { throw "Git verification failed." }
```

If Git is installed but not found, confirm its command-line PATH option and
reopen the parent application, or ask your workstation administrator to correct
PATH. Do not copy another machine's Git path into the package configuration.

## Network and credentials

Allow organization-approved HTTPS access to the package's upstream Git repositories, including github.com, even for Azure DevOps deployments. Use the approved proxy/corporate CA configuration where required; never disable TLS certificate verification. This local Git prerequisite is separate from GitHub/Azure DevOps permissions and PAT requirements; do not put tokens in Git URLs or documentation.

Installing Git does not require a GitHub account. Keep the existing platform
authentication, access approvals and other prerequisites in the customer guide.
No global Git identity, SSH key or credential change is required by these
installation/verification instructions.
