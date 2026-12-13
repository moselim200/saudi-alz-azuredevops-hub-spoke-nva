# Azure DevOps prerequisites for this deployment package

Applies to the Azure DevOps hub-spoke and Azure DevOps vWAN packages, targeting
Azure DevOps Services. A customer GitHub account is not required to use a
downloaded ZIP, but approved access to public GitHub dependencies is still needed.
GitHub Actions/PAT prerequisites do not apply to these Azure DevOps deployments.

## Configuration quick reference

Edit the existing entries in **`config\inputs.yaml`**; policy identity location is in **`config\platform-landing-zone.tfvars`**. Keep PAT placeholders and all other reviewed settings unchanged.

| Setting | Reader action / meaning |
| --- | --- |
| **`azure_devops_organization_name`** | Organization name only, not a full URL. |
| **`azure_devops_project_name`** | Approved project name; check existing content and collisions. |
| **`azure_devops_create_project`** | `true` creates a project; `false` uses an existing project by name. |
| **`use_self_hosted_agents`** | Retain `true` for this package's native ACI agents. |
| **`bootstrap_location`** | Bootstrap region for state, registry, network and runners/agents; editable default. |
| **`management_group_settings.location`** | Policy assignment/identity region, selected independently of bootstrap. |
| **`apply_approvers`** | Set valid platform reviewers before bootstrap; empty `[]` does not enforce human approval. |

## Organization, project and access

1. Use an Azure DevOps Services organization with Azure Repos and Pipelines enabled.
   The bootstrap user must have sufficient organization/project permissions to
   create or manage the project, repositories, pipelines, agent pools, variable
   groups, service connections, groups and approval checks. A PAT does not grant
   permissions its owner lacks. Arrange administrator help or approved delegated
   permissions before the session.
2. Set **`azure_devops_organization_name`** to the name, not the URL, and
   **`azure_devops_project_name`** to the intended project. Review visibility and
   names before creation. `azure_devops_create_project: true` creates a project;
   `false` references an existing project by name and needs appropriate access.
   Check existing contents and generated repository/pipeline/pool collisions.
3. Ensure the bootstrap user and reviewers have the access levels needed to use
   Repos/Pipelines; do not assume Stakeholder access suffices. Review organization
   policies for PAT creation, permitted scopes/lifetimes, project creation,
   agent-pool use and workload-identity-federated Azure service connections.

## Create two distinct PATs

In the target organization, open **User settings > Personal access tokens > New Token**. Choose the intended organization and **Show all scopes**. Use an approved
short bootstrap lifetime and a separately managed agent-token lifetime.

### token-1: bootstrap

| Scope | Required access |
| --- | --- |
| Agent Pools | Read & manage |
| Build | Read & execute |
| Code | Full |
| Environment | Read & manage |
| Graph | Read & manage |
| Pipeline Resources | Use & manage |
| Project and Team | Read, write & manage |
| Service Connections | Read, query & manage |
| Variable Groups | Read, create & manage |

### token-2: self-hosted agent registration

| Scope | Required access |
| --- | --- |
| Agent Pools | Read & manage |

Assign an expiration/renewal owner
and rotate before expiry using the approved process; do not require the maximum
allowed lifetime. Keep the two literal PAT placeholders in `config\inputs.yaml`.
Supply them only in the bootstrap PowerShell process:

```powershell
$env:TF_VAR_azure_devops_personal_access_token = Read-Host 'Bootstrap PAT' -MaskInput
$env:TF_VAR_azure_devops_agents_personal_access_token = Read-Host 'Agent-registration PAT' -MaskInput
```

Never store PAT values in YAML, source control, documents or URLs. Generated
bootstrap state/output can contain secrets; restrict access and retention.
Clear these process variables after bootstrap no longer needs them.

## Self-hosted agents, capacity and service connections

- These packages use native self-hosted ACI agents, not Microsoft-hosted agents.
  Bootstrap creates the agents/pool; do not create duplicate agents manually.
  Confirm online status, pool permissions, pipeline authorization, templates
  access, private backend connectivity and Azure/container/dependency egress.
- Check **Organization settings > Pipelines > Parallel jobs** for **SELF-HOSTED**
  capacity. Agent count is not concurrent-job entitlement. The current Services
  private-project free tier includes one self-hosted parallel job; additional
  entitlement can apply. Confirm the organization's allocation and purchase
  capacity only if needed. A Microsoft-hosted free-job request is not required
  for this package's self-hosted profile.
- Bootstrap creates separate plan/apply Azure Resource Manager service connections
  using workload identity federation and managed identities. Review trust,
  required templates, authorization and scope before use; avoid granting all
  pipelines access merely to clear an authorization prompt.
- PAT renewal and Azure federation/RBAC are separate tasks. Assign ownership for
  agent images, token rotation, pool security and service-connection checks.

## Reviewers and deployment controls

Use existing Azure DevOps user principal names in **`apply_approvers`**, not GitHub
usernames. Verify the users are present in the organization and resolvable before
bootstrap.

The pinned bootstrap places the apply approval check on the APPLY SERVICE
CONNECTION (endpoint); do not assume it is an environment approval. With `[]`,
**there is no human approval check**. With one approver, **requester self-approval** is
allowed. At least two distinct approvers are recommended for separation of
duties, but this does not mean both must approve every deployment.

The minimum-reviewer branch policy is enabled only when more than one approver
is supplied and **`create_branch_policies`** is true. Inspect the generated branch
policies, service-connection approval/required-template checks and pool/pipeline
authorization before pushing to main or manually running CD. Restrict untrusted
PR/template code from privileged deployment agents.

## Azure, workstation and network prerequisites

- Retain the Git installation/PATH checks in [Git installation and PATH checks](GIT-PREREQUISITE.md), PowerShell
  7.4+, Azure CLI, ALZ PowerShell 7.1.5, powershell-yaml and Terraform 1.14.9.
  Git is needed even after downloading the ZIP and for Azure DevOps deployments.
- Confirm the approved Azure tenant, existing parent management-group ID and
  four distinct platform subscriptions: Management, Connectivity, Identity and
  Security. Select the bootstrap subscription explicitly; it may be Management
  when approved. Do not reuse another deployment's subscriptions or state.
- The official Terraform bootstrap prerequisites specify **Owner** on the parent
  management group and each platform subscription. Also confirm effective
  permissions on a separate bootstrap subscription, including resource creation
  and role assignments. Activate approved time-bound access before bootstrap;
  do not assume a GitHub/DevOps administrator has Azure RBAC access.
- Approve **`bootstrap_location`** and independently
  **`management_group_settings.location`**; UAE North is only the editable default.
  Workload placement remains Saudi Arabia East. Check regional service/SKU
  availability, quota, inherited policies, names and IPAM before deployment.
- These packages create native self-hosted ACI runners/agents with private
  state-storage and ACR access. Review NAT/HTTPS outbound, private endpoint DNS
  and registry/storage connectivity from that network, not just your laptop.
  Permit approved Azure, source-control, container-image and Terraform dependency
  endpoints. Use approved proxy/CA settings; do not disable TLS verification.
- PATs authenticate bootstrap/source-control or runner/agent registration.
  Deployment jobs authenticate to Azure using federated managed identities.
  These are different permissions and credentials; a PAT does not grant Azure RBAC.

## Before the first deployment job

1. Confirm the generated runners/agents are online and the workflow/pipeline
   targets the intended repository, pool/labels and trusted templates.
2. Verify separate plan/apply identities and their federation settings, Azure
   role assignments and backend configuration. The pinned bootstrap assigns
   **Storage Blob Data Contributor** to both identities at the state-container
   scope. Management-group Reader/**Owner** is not a substitute for blob-data access.
3. Confirm private DNS/network access and data-plane permissions to the intended
   state account/container. For an init 403, check the identity used by the
   failing job, container-scoped RBAC, networking and propagation; do not grant
   broad extra roles or replace state as a troubleshooting shortcut.
4. Review the generated approval/branch controls before any main-branch push
   or manual CD run. Run CI/plan first, inspect the proposed changes, then use
   the approved CD/apply process. Bootstrap completion is not landing-zone
   deployment completion.
5. Run `Start-CustomerBootstrap.ps1 -CheckOnly -TerraformPath <verified-path>`
   after completing non-secret inputs, then follow the existing guide for
   authentication and bootstrap. CheckOnly is an offline configuration check,
   not proof of Azure/platform permissions, live connectivity or quota.

## Sources and scope

This 13 December 2026 supplement adds platform prerequisites to the existing
package; it does not change deployment code, input defaults, topology or state.
Published in place on the existing public repository main branch on 13 December 2026. The source pages below can evolve;
the retained package pins remain ALZ 7.1.5, starter v17.7.0 and Terraform 1.14.9.

- [Azure permissions](https://azure.github.io/Azure-Landing-Zones/accelerator/1_prerequisites/platform-subscriptions/)

- [Azure DevOps accelerator prerequisites](https://azure.github.io/Azure-Landing-Zones/accelerator/1_prerequisites/azuredevops/)
- [Parallel jobs and licensing](https://learn.microsoft.com/en-us/azure/devops/pipelines/licensing/concurrent-jobs?view=azure-devops)
