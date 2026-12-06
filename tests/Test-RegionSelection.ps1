#Requires -Version 7.0
[CmdletBinding()]
param(
  [Parameter(Mandatory)][string]$TerraformPath,
  [Parameter(Mandatory)][string]$ScratchPath
)

$ErrorActionPreference = "Stop"
$source = Split-Path -Parent $PSScriptRoot
if (Test-Path -LiteralPath $ScratchPath) { throw "Use a new empty scratch path." }
Copy-Item -LiteralPath $source -Destination $ScratchPath -Recurse
$launcher = Join-Path $ScratchPath "Start-CustomerBootstrap.ps1"
$inputsPath = Join-Path $ScratchPath "config\inputs.yaml"
$platformPath = Join-Path $ScratchPath "config\platform-landing-zone.tfvars"
$passed = 0
$global:RegionTestCalls = [System.Collections.Generic.List[object]]::new()

function Import-Module {
  param([string]$Name, [string]$RequiredVersion, [string]$ErrorAction)
  if ($Name -eq "ALZ") {
    if ($RequiredVersion -ne "7.1.5") { throw "Unexpected ALZ version." }
  } else { Microsoft.PowerShell.Core\Import-Module @PSBoundParameters }
}
function Deploy-Accelerator {
  param($inputs, $starterAdditionalFiles, $bootstrapModuleOverrideFolderPath, $output,
    [switch]$skipAlzModuleVersionRequirementsCheck)
  if (-not $skipAlzModuleVersionRequirementsCheck) { throw "Expected the pinned ALZ import." }
  $global:RegionTestCalls.Add($PSBoundParameters)
}
function Assert-Rejected {
  param([scriptblock]$Action, [string]$Message)
  $rejected = $false
  try { & $Action | Out-Null }
  catch {
    if ($_.Exception.Message -notmatch $Message) { throw }
    $rejected = $true
  }
  if (-not $rejected) { throw "Expected rejection matching '$Message'." }
}
function Set-Regions {
  param([string]$Bootstrap, [string]$Policy)
  [IO.File]::WriteAllText($inputsPath, $yaml.Replace('bootstrap_location: "uaenorth"', "bootstrap_location: `"$Bootstrap`""))
  $updated = [regex]::Replace($platform, '(?m)^  location\s*=\s*"uaenorth"', "  location = `"$Policy`"")
  [IO.File]::WriteAllText($platformPath, $updated)
  & $TerraformPath fmt $platformPath | Out-Null
  if ($LASTEXITCODE -ne 0) { throw "Failed to format test fixture." }
}

$yaml = Get-Content -LiteralPath $inputsPath -Raw
$platform = Get-Content -LiteralPath $platformPath -Raw
$replacements = @{
  "<parent-management-group-id>" = "synthetic-validation-parent"
  "<management-subscription-id>" = "00000000-0000-0000-0000-000000000002"
  "<identity-subscription-id>" = "00000000-0000-0000-0000-000000000004"
  "<connectivity-subscription-id>" = "00000000-0000-0000-0000-000000000003"
  "<security-subscription-id>" = "00000000-0000-0000-0000-000000000005"
  "<bootstrap-subscription-id>" = "00000000-0000-0000-0000-000000000002"
  "<customer-service-name>" = "exampletest"
  "<customer-environment-name>" = "test"
  "<github-organization>" = "exampleorg"
  "<azure-devops-organization>" = "exampleorg"
  "<azure-devops-project>" = "exampleproject"
}
foreach ($key in $replacements.Keys) { $yaml = $yaml.Replace($key, $replacements[$key]) }
$isAdo = $yaml -match 'bootstrap_module_name: "alz_azuredevops"'
$tokenKeys = if ($isAdo) {
  @("TF_VAR_azure_devops_personal_access_token", "TF_VAR_azure_devops_agents_personal_access_token")
} else {
  @("TF_VAR_github_personal_access_token", "TF_VAR_github_runners_personal_access_token")
}
$keys = @("ALZ_bootstrap_location", "TF_VAR_azure_location", "ALZ_management_group_settings",
  "TF_VAR_management_group_settings", "ALZ_output_folder_path", "ALZ_postfix_number",
  "TF_VAR_postfix_number", "ARM_PROVIDER_ENHANCED_VALIDATION", "ARM_PROVIDER_ENHANCED_VALIDATION_LOCATIONS") + $tokenKeys
$previous = @{}
foreach ($key in $keys) {
  $previous[$key] = [Environment]::GetEnvironmentVariable($key)
  Remove-Item -LiteralPath "Env:\$key" -ErrorAction SilentlyContinue
}
try {
  foreach ($pair in @(
      @("uaenorth", "uaenorth"), @("westeurope", "uaenorth"),
      @("uaenorth", "northeurope"), @("westeurope", "northeurope"),
      @("eastus2", "eastus2"))) {
    Set-Regions $pair[0] $pair[1]
    & $launcher -CheckOnly -TerraformPath $TerraformPath | Out-Null
    if ($global:RegionTestCalls.Count -ne 0 -or (Test-Path (Join-Path $ScratchPath "output"))) {
      throw "CheckOnly ran bootstrap or wrote output."
    }
    $passed++
  }
  foreach ($bad in @("", "West Europe", "<bootstrap-region>", "WESTEUROPE", "west/europe")) {
    Set-Regions $bad "uaenorth"
    Assert-Rejected { & $launcher -CheckOnly -TerraformPath $TerraformPath } "bootstrap_location.*canonical"
    $passed++
  }
  foreach ($bad in @("", "North Europe", "<policy-region>", "NORTHEUROPE", "north/europe")) {
    Set-Regions "westeurope" $bad
    Assert-Rejected { & $launcher -CheckOnly -TerraformPath $TerraformPath } "management_group_settings.location.*canonical"
    $passed++
  }
  Set-Regions "westeurope" "northeurope"
  foreach ($key in @("ALZ_bootstrap_location", "TF_VAR_azure_location")) {
    try {
      [Environment]::SetEnvironmentVariable($key, "eastus2")
      Assert-Rejected { & $launcher -CheckOnly -TerraformPath $TerraformPath } "Remove conflicting $key"
      $passed++
    } finally { Remove-Item -LiteralPath "Env:\$key" -ErrorAction SilentlyContinue }
  }
  foreach ($key in @("ALZ_management_group_settings", "TF_VAR_management_group_settings")) {
    try {
      [Environment]::SetEnvironmentVariable($key, '{"location":"eastus2"}')
      Assert-Rejected { & $launcher -CheckOnly -TerraformPath $TerraformPath } "Remove $key"
      $passed++
    } finally { Remove-Item -LiteralPath "Env:\$key" -ErrorAction SilentlyContinue }
  }
  $env:ALZ_bootstrap_location = "westeurope"
  $env:TF_VAR_azure_location = "westeurope"
  & $launcher -CheckOnly -TerraformPath $TerraformPath | Out-Null
  $passed++
  foreach ($key in $tokenKeys) { [Environment]::SetEnvironmentVariable($key, "synthetic-not-a-token") }
  & $launcher -TerraformPath $TerraformPath -Confirm:$false | Out-Null
  if ($global:RegionTestCalls.Count -ne 1) { throw "Expected one stubbed bootstrap invocation." }
  $captured = $global:RegionTestCalls[0]
  if (@($captured.inputs).Count -ne 2 -or $captured.inputs[0] -ne $inputsPath -or
      $captured.inputs[1] -ne $platformPath) { throw "Customer input forwarding changed." }
  $forwarded = Get-Content -LiteralPath $captured.inputs[0] -Raw | ConvertFrom-Yaml
  if ($forwarded.bootstrap_location -ne "westeurope") { throw "Bootstrap region was overwritten." }
  if ((Get-Content -LiteralPath $captured.inputs[1] -Raw) -notmatch 'location\s*=\s*"northeurope"' -or
      (Get-Content -LiteralPath $captured.inputs[1] -Raw) -notmatch 'starter_locations\s*=\s*\["saudiarabiaeast"\]') {
    throw "Independent policy identity or Saudi workload location was overwritten."
  }
  $passed++
} finally {
  foreach ($key in $keys) {
    if ($null -eq $previous[$key]) { Remove-Item -LiteralPath "Env:\$key" -ErrorAction SilentlyContinue }
    else { [Environment]::SetEnvironmentVariable($key, $previous[$key]) }
  }
  Remove-Variable -Name RegionTestCalls -Scope Global
}
Write-Output "PASS: $passed region-selection cases; bootstrap stubbed, no Azure or forge operations."
