function Add-GAEntraUserLicense{
    <#
        .SYNOPSIS
            Adds a license to a user.
        
        .DESCRIPTION
            Adds a license to a user.
        
        .PARAMETER License
            The official Microsoft product name of the product to be licensed. 
            This must match what Microsoft officially uses. 
            
            This is a required value and is case sensitive.

            For example, "Exchange Online (Plan 1)" is the official product name.

            To view all available product names:
                - https://learn.microsoft.com/en-us/entra/identity/users/licensing-service-plan-reference
                - https://admin.cloud.microsoft/?referrer=entra#/licenses
        
        .PARAMETER DisabledPlans
            The service plan names to disable for the product license. These must match the official
            Microsoft name of the service plans for the license. If a name does not match an existing
            plan, it will abort the operation.

            This is not required and is case sensitive.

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

    $privatePath = Split-Path -Path "$PSScriptRoot" -Parent | Split-Path -Parent | Join-Path -ChildPath "private"
    get-childitem -path "$privatePath\*.ps1" | % { . $_.FullName }

    $licenseTable = Get-Content -Raw "$privatePath\data\$GAEntraLicensesJson" | ConvertFrom-Json -AsHashTable

    $keys = [PSCustomObject]@{
        ServicePlans = "servicePlans"
        SkuId = "skuId"
    }

    <# FUNCTIONS #>
    function Test-License{
        <#
            .DESCRIPTION
                Checks if the given product name exists in the product table for the license.
            
            .OUTPUTS
                Boolean
        #>

        if(-not ($licenseTable.ContainsKey($License))){
            return $false
        }

        return $true
    }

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

        # NOTE: the plan must exist beforehand.
        # ensure Test-License is called prior to this call
        $productPlans = $licenseTable[$License][$keys.ServicePlans]

        $errors = @()

        foreach($plan in $disabledPlans){
            if(-not ($productPlans.ContainsKey($plan))){
                $errors += [PSCustomObject]@{
                    License = $License
                    ValidPlans = $productPlans
                    InvalidPlan = $plan
                    Reason = "The service plan does not exist"
                }
            }
        }

        return $errors
    }

    <# MAIN #>
    if(-not (Test-License)){
        write-error "The license '$License' does not exist"
        write-error "To view supported licenses, run Get-SupportedEntraLicenses"
        return
    }

    $disabledPlansErrors = Test-DisabledPlans 
    if($disabledPlansErrors.length -gt 0){
        write-error "An invalid plan was found in disabled plans"
        return $disabledPlansErrors
    }

    $product = $licenseTable[$License]
    $productPlans = $product[$keys.ServicePlans]

    $plansToDisable = @()
    foreach($plan in $DisabledPlans){
        $plansToDisable += $productPlans[$plan]
    }

    $requestBodies = @()

    foreach($user in $UserId){
        $body = [PSCustomObject]@{
            AddLicenses = @()
            RemoveLicenses = @() # not used here but is still required in the body
        }

        $assignedLicense = @{
            disabledPlans = $plansToDisable
            skuId = $product[$keys.SkuId]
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
    $responses = Invoke-Batch -Requests $batchRequests

    return $responses
}