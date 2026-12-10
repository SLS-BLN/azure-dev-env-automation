# Reusable VM provisioning runbook.
# Deploys a temporary development environment using Azure Template Specs.
# Intended for Azure Automation using a managed identity.
#
# Use Write-Output instead of Write-Host.
# This ensures messages are captured in Azure Automation job logs.

param(
    [Parameter(Mandatory)]
    [string]$ProjectName,

    [Parameter(Mandatory)]
    [ValidateSet("dev", "test", "prod")]
    [string]$Environment,

    [string]$Location = "germanywestcentral"
)

Connect-AzAccount -Identity | Out-Null

# Retrieve the VM administrator password from the Automation credential asset.
$cred = Get-AutomationPSCredential -Name 'vm-dev'
$SecurePassword = $cred.Password

Write-Output "========================================"
Write-Output "Provision-VM Runbook"
Write-Output "Project Name: $ProjectName"
Write-Output "Environment: $Environment"
Write-Output "Location: $Location"
Write-Output "========================================"

# Deploy resource group environment.

# Retrieve the resource group Template Spec.
$resourceGroupTemplate = Get-AzTemplateSpec `
    -ResourceGroupName "rg-dev-support" `
    -Name "ts-main"

$resourceGroupTemplateVersion = $resourceGroupTemplate.Versions |
    Sort-Object { [version]$_.Name } -Descending |
    Select-Object -First 1

$resourceGroupTemplateSpecId = $resourceGroupTemplateVersion.Id

$resourceGroupTemplateParams = @{
    project = $ProjectName
    environment = $Environment
    resourceGroupLocation = $Location
}

$ResourceGroupName = "rg-$Environment-$ProjectName"

# Deploy the resource group at subscription scope.
$resourceGroupDeployment = New-AzSubscriptionDeployment `
    -Name "deploy-$ProjectName-$Environment" `
    -Location $Location `
    -TemplateSpecId $resourceGroupTemplateSpecId `
    -TemplateParameterObject $resourceGroupTemplateParams 

Write-Output "========================================"
Write-Output "Resource Group Template Spec"
Write-Output "Version: $($resourceGroupTemplateVersion.Name)"
Write-Output "Resource Group: $ResourceGroupName"
Write-Output "Deployment State: $($resourceGroupDeployment.ProvisioningState)"
Write-Output "========================================"

# Deploy virtual machine environment.
$vmTemplate = Get-AzTemplateSpec `
    -ResourceGroupName "rg-dev-support" `
    -Name "ts-vm-dev"

$vmTemplateVersion = $vmTemplate.Versions |
    Sort-Object { [version]$_.Name } -Descending |
    Select-Object -First 1

$vmTemplateSpecId = $vmTemplateVersion.Id

# Generate deployment-specific values.
$timestamp = Get-Date -Format "yyyyMMddHHmmss"
$deallocateAfter = (Get-Date).ToUniversalTime().AddMinutes(65).ToString("o")

$vmTemplateParams = @{
    project = $ProjectName
    environment = $Environment
    adminPassword = $SecurePassword
    timestamp = $timestamp
    deallocateAfter = $deallocateAfter
}

# Deploy the development VM environment at resource group scope.

$vmDeployment = New-AzResourceGroupDeployment `
    -Name "deploy-vm-$ProjectName-$Environment" `
    -ResourceGroupName $ResourceGroupName `
    -TemplateSpecId $vmTemplateSpecId `
    -TemplateParameterObject $vmTemplateParams


Write-Output "========================================"
Write-Output "VM Template Spec"
Write-Output "Version: $($vmTemplateVersion.Name)"
Write-Output "Resource Group: $ResourceGroupName"
Write-Output "Deployment State: $($vmDeployment.ProvisioningState)"
Write-Output "========================================"

Write-Output "Provisioning runbook completed"