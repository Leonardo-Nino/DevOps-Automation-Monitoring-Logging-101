# deploy-test.ps1 - Updated for full Ansible automation with 4 VMs

param(
    [switch]$SkipVMs,
    [switch]$SkipConfig,
    [string]$RetryHost,
    [switch]$Verbose,
    [switch]$Destroy
)

Write-Host "AUTOMATION ALCHEMY - FULL SETUP TEST" -ForegroundColor Magenta
Write-Host "=====================================" -ForegroundColor Magenta

$ProjectRoot = $PSScriptRoot
$VagrantPath = "$ProjectRoot"
$AnsiblePath = "$ProjectRoot\ansible"

function Invoke-WSLCommand {
    param([string]$Command)

    Write-Host "WSL: $Command" -ForegroundColor Cyan

    $wslPath = $ProjectRoot -replace '\\', '/' -replace '^([A-Z]):', '/mnt/$1'
    $wslPath = $wslPath.ToLower()

    $wslCommand = "wsl -e bash -c `"cd '$wslPath' && export PATH=/usr/bin:/home/linuxbrew/.linuxbrew/bin:`$PATH && $Command`""

    if ($Verbose) {
        Write-Host "WSL Path: $wslPath" -ForegroundColor Gray
        Write-Host "Command: $wslCommand" -ForegroundColor Gray
    }

    Invoke-Expression $wslCommand

    if ($LASTEXITCODE -ne 0) {
        Write-Error "Command failed: $Command"
        exit 1
    }
}

function Install-WSLDependencies {
    Write-Host "Checking WSL dependencies..." -ForegroundColor Yellow

    # SSH Client
    Write-Host "Checking SSH client..." -ForegroundColor Gray
    try {
        Invoke-WSLCommand "which ssh"
        Write-Host "SSH client OK" -ForegroundColor Green
    } catch {
        Write-Host "Installing SSH client..." -ForegroundColor Yellow
        Invoke-WSLCommand "sudo apt update && sudo apt install -y openssh-client"
    }

    # Ansible
    Write-Host "Checking Ansible..." -ForegroundColor Gray
    try {
        Invoke-WSLCommand "ansible --version"
        Write-Host "Ansible OK" -ForegroundColor Green
    } catch {
        Write-Host "Installing Ansible..." -ForegroundColor Yellow
        Invoke-WSLCommand "sudo apt update && sudo apt install -y ansible"
    }
}

# function Wait-For-SSH {
#     param([string]$TargetIP)

#     Write-Host "Waiting for SSH on $TargetIP..." -ForegroundColor Yellow
#     $maxTries = 15
#     $tries = 0

#     while ($tries -lt $maxTries) {
#         try {
#             Invoke-WSLCommand "ssh -o BatchMode=yes -o ConnectTimeout=2 devops@$TargetIP exit"
#             Write-Host "$TargetIP is reachable via SSH" -ForegroundColor Green
#             return
#         } catch {
#             Start-Sleep -Seconds 5
#             $tries++
#         }
#     }

#     Write-Error "SSH still not available on $TargetIP after $maxTries attempts"
# }

if ($Destroy) {
    Write-Host "Destroying VMs..." -ForegroundColor Red
    cd $VagrantPath
    vagrant destroy -f
    exit 0
}

if (-not $SkipVMs) {
    Write-Host "Bringing up VMs..." -ForegroundColor Cyan
    cd $VagrantPath
    vagrant up
}

Install-WSLDependencies

if (-not $SkipConfig) {
     # Wait for all VMs to be reachable via SSH
    # $vmIps = @("10.20.30.10", "10.20.30.20", "10.20.30.31", "10.20.30.32")
    # foreach ($ip in $vmIps) {
    #     Wait-For-SSH -TargetIP $ip
    # }


    Write-Host "`n Running Ansible playbook..." -ForegroundColor Green

    if ($RetryHost) {
        Write-Host "Retrying on host $RetryHost only..." -ForegroundColor Cyan
        Invoke-WSLCommand "ANSIBLE_ROLES_PATH=ansible/roles ansible-playbook -i ansible/inventories/vms/hosts.ini ansible/playbooks/setup.yml --limit $RetryHost"
    } else {
        Invoke-WSLCommand "ANSIBLE_ROLES_PATH=ansible/roles ansible-playbook -i ansible/inventories/vms/hosts.ini ansible/playbooks/setup.yml"
    }
}


# Cleanup old SSH known_hosts entries to avoid key mismatch issues
Write-Host "`n Cleaning up old SSH host keys from known_hosts..." -ForegroundColor Yellow
$vmIps = @("10.20.30.10", "10.20.30.20", "10.20.30.31", "10.20.30.32","10.20.30.50")
foreach ($ip in $vmIps) {
    Invoke-WSLCommand "ssh-keygen -R $ip"
}

$windowsKnownHosts = " C:\Users\leona\.ssh\known_hosts
if (Test-Path $windowsKnownHosts) {
    foreach ($ip in $vmIps) {
        Write-Host "Removing $ip from Windows known_hosts..." -ForegroundColor Gray
        & ssh-keygen.exe -R $ip -f $windowsKnownHosts | Out-Null
    }
}

Write-Host "`n Done." -ForegroundColor Green