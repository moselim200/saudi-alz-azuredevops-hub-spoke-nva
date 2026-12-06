# Customer-selected bootstrap and policy identity regions

This region-portability revision supersedes fixed UAE North statements in earlier
guides and validation reports. UAE North remains an editable example/default,
not a mandatory region. The bootstrap and policy identity regions are independent.
This revision is published on the existing repository main branch. No live Azure deployment or region migration was performed.

## Set the two existing inputs

In `config\inputs.yaml`, select the bootstrap region:

```yaml
bootstrap_location: "westeurope"
```

In `config\platform-landing-zone.tfvars`, select the policy assignment identity
region using the existing management-group settings:

```hcl
management_group_settings = {
  # Retain all other existing settings in this block.
  location = "northeurope"
}
```

Edit the existing `location` entry; do not replace the full block with this example.
Use canonical Azure region names (for example `westeurope`, not `West Europe`).
The regions may be the same or different. No input is silently rewritten.

| Setting | Controls | Does not control |
|---|---|---|
| `bootstrap_location` | Bootstrap state storage, registry, runner/agent networking, runners/agents and pipeline managed identities | Saudi workloads or policy assignment identities |
| `management_group_settings.location` | Default location of policy assignments that require a location, including their system-assigned managed identities | Bootstrap resources or resources created by policy |
| `starter_locations = ["saudiarabiaeast"]` | Saudi workload/platform network placement and retained policy resource-location replacements | Bootstrap or policy identity region |

Keep all other customer inputs, policies, IP plans, networking omissions, versions
and location-validation compatibility guards unchanged. Assignment-specific location
overrides, if added later, can override the default policy location and require review.

## Before a new bootstrap

1. Obtain customer approval for both regions and any residency exceptions.
2. Verify service/SKU availability and quota in the chosen bootstrap region:
   storage, ACR, ACI/self-hosted agents or runners, managed identities, networking,
   NAT/public IPs and private endpoints as configured by this package.
3. Verify managed identity and Azure Policy support, permissions and inherited
   allowed-location policies for the selected policy identity region.
4. Complete customer inputs and run the existing launcher with `-CheckOnly` and
   Terraform 1.14.9. Offline checks validate syntax and profile consistency, not
   real Azure service support or capacity.
5. Review the normal bootstrap plan before approval. Keep the existing private
   networking, credential handling and workflow approval requirements.

Conflicting process overrides for `ALZ_bootstrap_location`, `TF_VAR_azure_location`,
`ALZ_management_group_settings` or `TF_VAR_management_group_settings` are rejected
so the reviewed files remain authoritative. Same-valued bootstrap region overrides
are accepted. Do not copy tokens or secrets into YAML, tfvars or customer packages.

The package accepts canonical region syntax; this is not an allowlist of supported
Azure regions. A correctly spelled but unavailable region can still fail deployment.
Previous Saudi policy identity failures are not proof that Saudi identity placement
is now available. Confirm it for the target tenant/subscription before selecting it.

## Existing environments

Do not rerun bootstrap just to change policy identity placement.
The generated platform repository uses `platform-landing-zone.auto.tfvars`;
edit `management_group_settings.location` there and review the plan with the same
state. Changing policy assignment locations may recreate assignments/identities and
affect role assignments or remediation. Review impact and migration separately.

Changing `bootstrap_location` is NOT an in-place migration of existing bootstrap
infrastructure. It may change names and replace state storage, runners/agents,
networking and identities. Preserve the existing backend, state, output and resources.
Plan an explicit state/backend and pipeline migration before changing an already
deployed bootstrap. Do not destroy/recreate bootstrap as an automatic workaround.

## Validation scope

See `REGION-VALIDATION.json` for this revision's focused offline checks. Older
validation reports describe their original revisions, not live support for newly
selected regions. No production-readiness or security-scan certification is implied.
