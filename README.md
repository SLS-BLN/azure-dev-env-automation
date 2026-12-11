# Azure Development VM Provisioning

## Overview

This project provides an automated solution for provisioning temporary development environments in Microsoft Azure.

The solution uses Azure Automation Accounts, Azure Template Specs, and Azure Bastion Developer to deploy a Windows Server virtual machine and supporting infrastructure on demand. Development environments are automatically deallocated after a predefined period to reduce operational costs.

The project was implemented as a proof of concept for Infrastructure as Code (IaC), Azure Automation, and Modern Workplace administration.

> [!NOTE]
> The solution demonstrates how Azure-native services can be combined to automate provisioning, access management, lifecycle management, and cost control for temporary development environments.

---

## Solution Architecture

The provisioning and lifecycle management process consists of two Template Specs and two Azure Automation runbooks. One runbook provisions development environments. The second runbook performs automated lifecycle management. It identifies and deallocates expired virtual machines across all development environments.

```text
Provision-VM Runbook
        |
        v
Resource Group Template Spec
        |
        v
Resource Group
        |
        v
VM Template Spec
        |
        v
VM + supporting resources
        |
        v
DeallocateAfter tag
        |
        └──────────────┐
                       v
Hourly Schedule → Deallocate-VM Runbook
                       |
                       v
             Deallocate expired VMs
```

![List of Azure resources provisioned for the virtual machine](image-1.png)
*Provisioned Azure Resources*


---

## Features

- Automated development VM provisioning
- Azure Automation runbook execution
- Managed Identity authentication
- Azure Template Specs for versioned infrastructure deployments
- Azure Bastion Developer for browser-based administration
- Secure password storage using Azure Automation credentials
- Automatic VM deallocation based on expiration tags
- Infrastructure versioning through Template Specs
- Centralized deployment logging

## Design Decisions

Several implementation approaches were considered for lifecycle management, including:

- Azure Automation
- Azure Functions
- Azure DevOps Pipelines
- GitHub Actions
- Azure VM Auto-shutdown

**Azure Automation** was selected because the requirement is operational rather than deployment-focused.

- Deployment and lifecycle management are separated.
- VM deallocation operates independently of application releases.
- Native scheduling is available without additional infrastructure.
- Managed Identities eliminate the need for secrets and service credentials.
- New development environments are onboarded automatically through tagging.
- A single runbook can manage any number of development VMs.
- No modifications are required when additional environments are deployed.

> [!IMPORTANT]
> The solution uses a **tag-based** architecture. Each VM receives a `DeallocateAfter` timestamp during deployment. The lifecycle runbook evaluates this value and automatically manages expired environments across the platform.

This approach allows infrastructure provisioning and lifecycle management to remain loosely coupled, scalable, and easy to maintain.

---

## Deployment Workflow

### 1. Runbook Execution

The provisioning process starts when the `Provision-VM` Azure Automation runbook is executed.

### Runbook Parameters

| Parameter | Required | Description |
|------------|------------|------------|
| ProjectName | Yes | Project identifier |
| Environment | Yes | Deployment environment (dev, test, prod) |
| Location | No | Azure deployment region. Defaults to germanywestcentral. |

#### Example

```powershell
Start-AzAutomationRunbook `
    -AutomationAccountName "aa-dev-automation" `
    -ResourceGroupName "rg-dev-support" `
    -Name "Provision-VM" `
    -Parameters @{
        ProjectName = "demo"
        Environment = "dev"
    }
```

### 2. Resource Group Deployment

The runbook retrieves the latest version of the Resource Group Template Spec and deploys a dedicated resource group.

### 3. VM Environment Deployment

The runbook retrieves the latest version of the VM Template Spec and deploys:

- Windows Server 2025 Azure Edition
- Virtual Network
- Subnet
- Network Security Group
- Public IP
- Azure Bastion Developer

The VM uses a public IP address for outbound internet connectivity, including Windows activation, updates, and general internet access. Administrative access is provided exclusively through Azure Bastion Developer. The public IP address is not used for administration.


![Screenshot of the virtual machine displayed in a web browser](image.png)
*Successfully Provisioned Development Environment*

### 4. Automatic Lifecycle Management

During provisioning, each VM receives a `DeallocateAfter` tag containing an expiration timestamp.

The `Deallocate-VM` Azure Automation runbook is linked to an hourly Azure Automation schedule. During each execution, the runbook evaluates all tagged virtual machines and deallocates environments whose expiration timestamp has passed.

The runbook skips VMs without a `DeallocateAfter` tag and logs and skips values it cannot parse. Valid tag values are converted to UTC before comparison with the current time.

---

## Components

### Automation in Azure

| Component | Purpose |
|---|---|
| Automation Account | Executes provisioning and lifecycle management tasks |
| `Provision-VM` runbook | Deploys development environments |
| `Deallocate-VM` runbook | Evaluates expiration tags and deallocates expired VMs |
| Automation Schedule | Starts the `Deallocate-VM` runbook hourly |
| Managed Identity | Authenticates against Azure resources |
| Credential Asset | Stores the VM administrator password |



### Infrastructure

| Resource | Purpose |
|------------|------------|
| Resource Group | Environment container |
| Virtual Machine | Development workstation |
| Virtual Network | Private network |
| Subnet | VM subnet |
| Network Security Group | Network protection |
| Public IP | Outbound internet connectivity |
| Azure Bastion Developer | Secure browser-based access |

### Template Specs

Bicep templates are maintained in VS Code, compiled to ARM JSON templates, and published as versioned Azure Template Specs. Each Bicep file maps to its generated ARM JSON template and the corresponding Template Spec.

| Bicep source | Generated ARM JSON | Template Spec | Purpose |
|---|---|---|---|
| `rg.bicep` | `build/rg.json` | `ts-rg` | Resource group deployment |
| `vm-dev.bicep` | `build/vm-dev.json` | `ts-vm-dev` | Development VM environment deployment |

<br>

> [!NOTE]
> Azure Template Specs store ARM templates in JSON. This workflow therefore builds each Bicep file into ARM JSON before publishing it as a Template Spec.
> 
<br>

#### Build and Publish

##### Build the ARM JSON templates:

```bash
az bicep build --file rg.bicep --outfile build/rg.json
az bicep build --file vm-dev.bicep --outfile build/vm-dev.json
```

##### Publish the Template Spec:


```bash 
# RG
az ts create --resource-group rg-dev-support --name ts-rg --version <version> --template-file build/rg.json --location germanywestcentral
```


```bash
# VM
az ts create --resource-group rg-dev-support --name ts-vm-dev --version <version> --template-file build/vm-dev.json --location germanywestcentral
```

---

## Security Considerations

The solution applies the following security controls:

- Managed Identity authentication
- No hardcoded Azure credentials
- Azure Automation Credential Assets for password storage
- Trusted Launch enabled
- Secure Boot enabled
- vTPM enabled
- Access through Azure Bastion Developer

---

## Project Structure

```text
.
├── attachments/
├── build/
│   ├── rg.json
│   └── vm-dev.json
├── imports/
│   └── vm-import-from-azure.bicep
├── .gitignore
├── deallocate-vm.ps1
├── provision-vm.ps1
├── README.md
├── rg.bicep
└── vm-dev.bicep
```

The `imports/` directory contains the Bicep template exported from the Azure portal while configuring a VM. It serves as a reference for developing the project’s Infrastructure as Code templates.

---

## Versioning

Template Specs are versioned using semantic versioning.

Example:

```text
1.0.0
1.1.0
1.1.1
```

The runbook automatically deploys the latest available Template Spec version.

---

## Lessons Learned

Key findings from this project:

- Azure Template Specs simplify infrastructure versioning.
- Managed Identities remove the need for credential management.
- Azure Automation is well suited for self-service infrastructure provisioning.
- Public IP connectivity was required for unrestricted outbound internet access.
- Azure Bastion Developer provides a cost-effective administration option for lab and learning environments.
- Separating infrastructure deployment from lifecycle management results in a cleaner architecture.

---

## Future Enhancements

The current solution automates VM provisioning and lifecycle management.

By extending the existing architecture, the solution could evolve into a fully managed developer workspace platform.

> [!TIP]
> Microsoft Intune could extend the solution beyond provisioning and lifecycle management by adding centralized configuration, software deployment, security baselines, and compliance management.

Potential enhancements include:

- Microsoft Entra ID sign-in
- Microsoft Intune integration
- Automated device configuration
- Automated software provisioning
- Python installation
- Visual Studio Code installation
- PowerShell 7 installation
- Security baselines
- Compliance policies
- User notifications
- Inactivity-based shutdown
- Self-service deployment portal

This would enable automated provisioning, configuration, software deployment, governance, and retirement of development environments through a single Azure-native architecture.

---

## Author

Stefan Schlicker

Project created as part of Microsoft Azure and Microsoft 365 administration training.

