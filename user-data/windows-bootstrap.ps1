<powershell>
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Enable SSM and CloudWatch Agent
Start-Service AmazonSSMAgent
Set-Service AmazonSSMAgent -StartupType Automatic

# Install Chocolatey for tooling
if (-not (Get-Command choco -ErrorAction SilentlyContinue)) {
    Set-ExecutionPolicy Bypass -Scope Process -Force
    [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
    Invoke-Expression ((New-Object System.Net.WebClient).DownloadString('https://chocolatey.org/install.ps1'))
}

choco install awscli -y
choco install sysinternals -y

# Marker file for lab automation
New-Item -ItemType Directory -Path 'C:\dfir-lab' -Force | Out-Null
Set-Content -Path 'C:\dfir-lab\marker.txt' -Value 'dfir-windows-lab'
</powershell>
