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

Write-Output "Connected to Azure"
Write-Output "ProjectName: $ProjectName"
Write-Output "Environment: $Environment"
Write-Output "Location: $Location"

# Deploy resource group environment.

# Retrieve the resource group Template Spec.
$template = Get-AzTemplateSpec `
    -ResourceGroupName "rg-dev-support" `
    -Name "ts-main"

$templateSpecId = $template.Versions[0].Id

$templateParams = @{
    project = $ProjectName
    environment = $Environment
    resourceGroupLocation = $Location
}

$ResourceGroupName = "rg-$Environment-$ProjectName"

Write-Output "Deploying resource group Template Spec..."
Write-Output "Target Resource Group: $ResourceGroupName"

# Deploy the resource group at subscription scope.
$resourceGroupDeployment = New-AzSubscriptionDeployment `
    -Name "deploy-$ProjectName-$Environment" `
    -Location $Location `
    -TemplateSpecId $templateSpecId `
    -TemplateParameterObject $templateParams 

Write-Output "Resource Group deployment completed"
Write-Output "Deployment State: $($resourceGroupDeployment.ProvisioningState)"

# Deploy virtual machine environment.
$vmTemplate = Get-AzTemplateSpec `
    -ResourceGroupName "rg-dev-support" `
    -Name "ts-vm-dev"

$vmTemplateSpecId = $vmTemplate.Versions[0].Id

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
Write-Output "Deploying VM Template Spec..."
Write-Output "Target Resource Group: $ResourceGroupName"

$vmDeployment = New-AzResourceGroupDeployment `
    -Name "deploy-vm-$ProjectName-$Environment" `
    -ResourceGroupName $ResourceGroupName `
    -TemplateSpecId $vmTemplateSpecId `
    -TemplateParameterObject $vmTemplateParams

Write-Output "VM deployment completed"
Write-Output "Deployment State: $($vmDeployment.ProvisioningState)"
Write-Output "Provisioning runbook completed"