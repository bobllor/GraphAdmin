function Add-EntraUserLicense{
    <#
        .SYNOPSIS
            Adds a license to a user.
        
        .DESCRIPTION
            Adds a license to a user.
        
        .PARAMETER License
            The official Microsoft product name of the product to be licensed. 
            This must match what Microsoft officially uses. 
            
            This is a required value and is case insensitive.

            For example, "Exchange Online (Plan 1)" is the official product name.

            To view all available product names:
                - https://learn.microsoft.com/en-us/entra/identity/users/licensing-service-plan-reference
                - https://admin.cloud.microsoft/?referrer=entra#/licenses
        
        .PARAMETER DisabledPlans
            The service plan names to disable for the product license. These must match the official
            Microsoft name of the service plans for the license. If a name does not match an existing
            plan, it will abort the operation.

            This is not required and is case insensitive.

            For example, "To-Do (Plan 1)" is the official product name of the plan that is
            under the "Exchange Online (Plan 1)" license.

            To view all available service plan names:
                - https://learn.microsoft.com/en-us/entra/identity/users/licensing-service-plan-reference
                - https://admin.cloud.microsoft/?referrer=entra#/licenses
        
        .NOTES
            Author: Tri Nguyen
            Date: December 16th, 2026
    #>

    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string[]] $UserId,
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string] $License,
        [string[]] $DisabledPlans
    )

    $PrivatePath = Split-Path -Path "$PSScriptRoot" -Parent | Split-Path -Parent | Join-Path -ChildPath "private"
    get-childitem -path "$PrivatePath\*.ps1" | % { . $_.FullName }
    $constants = Import-PowerShellDataFile -Path "$PrivatePath\data\ModuleConstants.psd1"

    $CsvPath = Join-Path -Path "$privatePath" -ChildPath "data\$($constants.EntraLicensesCsvFile)"

    function Test-DisabledPlans{
        <#
            .DESCRIPTION
                Checks if the given disabled plans exist in the product's plan
                entries.

                If successful, it will return an empty collection. If there are failures, it will return
                a collection of PSCustomObject of the errors.
            
            .OUTPUTS
                System.Management.Automation.PSCustomObject[]
        #>
        param(
            [Parameter(Mandatory)]
            [string[]] $LicensePlans
        )

        $errors = @()

        foreach($plan in $DisabledPlans){
            if($plan -notin $LicensePlans){
                $errors += [PSCustomObject]@{
                    ValidPlans = $LicensePlans
                    InvalidPlan = $plan
                    Reason = "The service plan does not exist"
                }
            }
        }

        return $errors
    }

    <# MAIN #>
    $licenseData = $null
    try{
        $licenseData = Get-CsvEntraLicense -CsvPath $CsvPath -ProductName $License
    }catch{
        write-error "$($_.Exception.Message)"
        write-error "To view supported licenses, run Get-SupportedEntraLicenses"
        return
    }

    # TODO: add support for sku part number and sku IDs
    $disabledPlansErrors = Test-DisabledPlans -LicensePlans $licenseData.servicePlans.displayName
    if($disabledPlansErrors.length -gt 0){
        write-error "An invalid plan was found in disabled plans"
        return $disabledPlansErrors
    }

    $licenseServicePlans = $licenseData.servicePlans

    $plansToDisable = @()
    foreach($plan in $DisabledPlans){
        # TODO: look into if -like or -eq should be used, depending on what is done in the future
        $serviceLicense = $licenseServicePlans | where {$_.displayName -like "$plan"}
        $plansToDisable += $serviceLicense.skuId
    }

    $requestBodies = @()

    foreach($user in $UserId){
        $body = [PSCustomObject]@{
            AddLicenses = @()
            RemoveLicenses = @() # not used here but is still required in the body
        }

        $assignedLicense = @{
            disabledPlans = $plansToDisable
            skuId = $licenseData.skuId
        }

        $body.addLicenses += $assignedLicense

        $request = @{
            id = (New-Guid).Guid
            url = "/users/$user/assignLicense"
            method = "POST"
            headers = @{
                "content-type" = "application/json"
            }
            body = $body
        }

        $requestBodies += $request
    }
    
    $batchRequests = New-BatchRequestCollection -Collection $requestBodies
    # TODO: format into proper output
    $batchRes = Invoke-Batch -Requests $batchRequests
    $responses = ConvertFrom-BatchResponse -BatchResponse $batchRes -SuccessCodes @(200, 203, 204)

    return $responses
}