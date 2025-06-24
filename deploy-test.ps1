# deploy-test.ps1 - Test One-Click Deployment
# Script para probar automatizacion basica con 2 VMs

param(
    [switch]$SkipVMs,
    [switch]$SkipConfig,
    [switch]$Verbose,
    [switch]$Destroy
)

Write-Host "TEST AUTOMATION - Security Hardening" -ForegroundColor Magenta
Write-Host "=====================================" -ForegroundColor Magenta

# Configuracion
$ProjectRoot = $PSScriptRoot
$VagrantPath = "$ProjectRoot"
$AnsiblePath = "$ProjectRoot\ansible"

# Funcion para ejecutar comandos en WSL desde PowerShell
function Invoke-WSLCommand {
    param([string]$Command)
    
    Write-Host "WSL: $Command" -ForegroundColor Cyan
    
    # Convertir ruta de Windows a WSL correctamente
    $wslPath = $ProjectRoot -replace '\\', '/' -replace '^([A-Z]):', '/mnt/$1' 
    $wslPath = $wslPath.ToLower()
    
    # Asegurar que Homebrew esté en el PATH para encontrar ansible y SSH esté disponible
    $wslCommand = "wsl -e bash -c `"cd '$wslPath' && export PATH=/usr/bin:/home/linuxbrew/.linuxbrew/bin:`$PATH && $Command`""
    
    if ($Verbose) {
        Write-Host "Ruta WSL: $wslPath" -ForegroundColor Gray
        Write-Host "Comando: $wslCommand" -ForegroundColor Gray
    }
    
    Invoke-Expression $wslCommand
    
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Error: $Command"
        exit 1
    }
}

# Funcion para instalar dependencias en WSL
function Install-WSLDependencies {
    Write-Host "Verificando e instalando dependencias en WSL..." -ForegroundColor Yellow
    
    # Verificar y instalar SSH client
    Write-Host "Verificando SSH client..." -ForegroundColor Gray
    $sshCheck = "wsl -e bash -c `"which ssh`""
    try {
        Invoke-Expression $sshCheck
        if ($LASTEXITCODE -eq 0) {
            Write-Host "SSH client ya instalado" -ForegroundColor Green
        }
    } catch {
        Write-Host "Instalando SSH client..." -ForegroundColor Yellow
        wsl -e bash -c "sudo apt update && sudo apt install -y openssh-client"
        if ($LASTEXITCODE -ne 0) {
            Write-Error "Error instalando SSH client"
            exit 1
        }
        Write-Host "SSH client instalado" -ForegroundColor Green
    }
    
    # Verificar Ansible
    Write-Host "Verificando Ansible..." -ForegroundColor Gray
    try {
        Invoke-WSLCommand "ansible --version"
        Write-Host "Ansible OK" -ForegroundColor Green
    } catch {
        Write-Host "Ansible no encontrado. Instalando via Homebrew..." -ForegroundColor Yellow
        wsl -e bash -c "export PATH=/usr/bin:/home/linuxbrew/.linuxbrew/bin:`$PATH && brew install ansible"
        if ($LASTEXITCODE -ne 0) {
            Write-Error "Error instalando Ansible. Instala Homebrew primero: /bin/bash -c `"`$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)`""
            exit 1
        }
        Write-Host "Ansible instalado" -ForegroundColor Green
    }
}

# Funcion para verificar si las VMs estan listas
function Wait-ForVMs {
    Write-Host "Esperando a que las VMs esten listas..." -ForegroundColor Yellow
    
    $maxAttempts = 10
    $attempt = 0
    
    do {
        $attempt++
        Write-Host "Intento $attempt/$maxAttempts - Verificando conectividad..." -ForegroundColor Gray
        
        try {
            Invoke-WSLCommand "ansible all -i ansible/inventory -m ping --timeout=10"
            Write-Host "VMs listas para configuracion" -ForegroundColor Green
            return $true
        } catch {
            if ($attempt -lt $maxAttempts) {
                Write-Host "VMs no listas, esperando 30 segundos..." -ForegroundColor Yellow
                Start-Sleep -Seconds 30
            }
        }
    } while ($attempt -lt $maxAttempts)
    
    Write-Error "Las VMs no respondieron despues de $maxAttempts intentos"
    return $false
}

# Opcion para destruir todo
if ($Destroy) {
    Write-Host "Destruyendo infraestructura de test..." -ForegroundColor Red
    Set-Location $VagrantPath
    vagrant destroy -f
    Write-Host "Test environment destruido" -ForegroundColor Green
    exit 0
}

# Paso 1: Verificar prerrequisitos
Write-Host "`nVerificando prerrequisitos..." -ForegroundColor Yellow

# Verificar Vagrant
if (-not (Get-Command vagrant -ErrorAction SilentlyContinue)) {
    Write-Error "Vagrant no encontrado"
    exit 1
}
Write-Host "Vagrant OK" -ForegroundColor Green

# Verificar WSL
try {
    wsl --status | Out-Null
    Write-Host "WSL OK" -ForegroundColor Green
} catch {
    Write-Error "WSL no disponible"
    exit 1
}

# Instalar dependencias en WSL
Install-WSLDependencies

# Paso 2: Crear VMs
if (-not $SkipVMs) {
    Write-Host "`nCreando VMs de test..." -ForegroundColor Yellow
    
    Set-Location $VagrantPath
    
    # Limpiar VMs existentes
    Write-Host "Limpiando VMs existentes..." -ForegroundColor Gray
    vagrant destroy -f 2>$null
    
    # Crear nuevas VMs
    Write-Host "Creando 2 VMs (webserver + dbserver)..." -ForegroundColor Yellow
    vagrant up
    
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Error creando VMs"
        exit 1
    }
    
    Write-Host "VMs creadas" -ForegroundColor Green
    
    # Mostrar estado
    Write-Host "`nEstado VMs:" -ForegroundColor Cyan
    vagrant status
    
    # Esperar a que esten listas
    if (-not (Wait-ForVMs)) {
        exit 1
    }
}

# Paso 3: Configurar seguridad
if (-not $SkipConfig) {
    Write-Host "`nAplicando configuracion de seguridad..." -ForegroundColor Yellow
    
    # Verificar conectividad inicial
    Write-Host "Test conectividad inicial..." -ForegroundColor Cyan
    Invoke-WSLCommand "ansible all -i ansible/inventory -m ping"
    
    # Ejecutar configuracion completa
    Write-Host "Creando usuario devops..." -ForegroundColor Yellow
    Invoke-WSLCommand "ansible-playbook -i ansible/inventory ansible/site.yml --tags common"
    
    Write-Host "Configurando SSH seguro..." -ForegroundColor Yellow
    Invoke-WSLCommand "ansible-playbook -i ansible/inventory ansible/site.yml --tags ssh"
    
    Write-Host "Configurando firewall..." -ForegroundColor Yellow
    Invoke-WSLCommand "ansible-playbook -i ansible/inventory ansible/site.yml --tags firewall"
    
    Write-Host "Configuracion de seguridad completada" -ForegroundColor Green
}

# Paso 4: Verificaciones
Write-Host "`nVerificando configuracion..." -ForegroundColor Yellow

Write-Host "Test conectividad post-configuracion..." -ForegroundColor Cyan
Invoke-WSLCommand "ansible all -i ansible/inventory -m ping"

Write-Host "Verificando usuario devops..." -ForegroundColor Cyan
Invoke-WSLCommand "ansible all -i ansible/inventory -a 'id devops'"

Write-Host "Estado del firewall..." -ForegroundColor Cyan
Invoke-WSLCommand "ansible all -i ansible/inventory -a 'ufw status' --become"

Write-Host "Servicios SSH..." -ForegroundColor Cyan
Invoke-WSLCommand "ansible all -i ansible/inventory -a 'systemctl status ssh' --become"

# Paso 5: Test manual de SSH con usuario devops
Write-Host "`nTesting SSH con usuario devops..." -ForegroundColor Yellow
Write-Host "Deberias poder conectarte con:" -ForegroundColor Cyan
Write-Host "   ssh -i ~/.vagrant.d/insecure_private_key -p 3310 devops@127.0.0.1" -ForegroundColor Gray
Write-Host "   ssh -i ~/.vagrant.d/insecure_private_key -p 3320 devops@127.0.0.1" -ForegroundColor Gray

# Resultados finales
Write-Host "`nTEST COMPLETADO!" -ForegroundColor Green
Write-Host "================" -ForegroundColor Green

Write-Host "`nConfiguracion aplicada:" -ForegroundColor Cyan
Write-Host "Usuario devops creado con privilegios sudo" -ForegroundColor White
Write-Host "SSH configurado para solo key authentication" -ForegroundColor White
Write-Host "Root login deshabilitado" -ForegroundColor White
Write-Host "Interfaces no utilizadas deshabilitadas" -ForegroundColor White
Write-Host "UFW firewall configurado y activo" -ForegroundColor White
Write-Host "Umask seguro (027) configurado" -ForegroundColor White
Write-Host "Actualizaciones automaticas habilitadas" -ForegroundColor White

Write-Host "`nAcceso a VMs:" -ForegroundColor Cyan
Write-Host "WebServer:  ssh devops@127.0.0.1 -p 3310" -ForegroundColor Yellow
Write-Host "DBServer:   ssh devops@127.0.0.1 -p 3320" -ForegroundColor Yellow
Write-Host "IPs internas: 10.0.50.10 (web), 10.0.50.20 (db)" -ForegroundColor Yellow

Write-Host "`nComandos utiles:" -ForegroundColor Cyan
Write-Host "Re-ejecutar config: .\deploy-test.ps1 -SkipVMs" -ForegroundColor Gray
Write-Host "Destruir todo:      .\deploy-test.ps1 -Destroy" -ForegroundColor Gray
Write-Host "Ver logs:           vagrant ssh webserver" -ForegroundColor Gray

Write-Host "`nTest listo para validacion manual!" -ForegroundColor Magenta