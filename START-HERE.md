Complete [Azure DevOps platform prerequisites](docs/AZURE-DEVOPS-PREREQUISITES.md) before bootstrap. Keep the existing Git/tool, Azure and regional checks.

Before bootstrap, [install Git and verify it is on PATH](docs/GIT-PREREQUISITE.md) in the same PowerShell session used for deployment. Downloading this package as a ZIP does not remove this prerequisite.

> **Region-portability revision:** Bootstrap and policy identity regions are now
> independent customer inputs. UAE North is only the retained default.
> Read [region selection and existing-state cautions](docs/REGION-SELECTION.md)
> before the historical instructions below. No automatic migration or live region validation is implied.

# Start here - Hub-spoke NVA-ready

Read `docs\CUSTOMER-INSTRUCTIONS.md` or `docs/CUSTOMER-GUIDE-HUB-SPOKE-AZUREDEVOPS.docx`.

The Word and Markdown guides include all prerequisites, bootstrap commands, exact changed files and the source-to-generated pipeline mapping. Use a fresh approved lab; do not apply blindly.
