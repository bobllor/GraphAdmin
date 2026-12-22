function Get-CsvEntraLicense{
    <#
        .DESCRIPTION
            Retrieves an Entra ID license and its service plans.
        
        .OUTPUTS
            System.Management.Automation.PSCustomObject
        
        .NOTES
            The function will throw errors, they must be caught.
    #>
    [CmdletBinding(DefaultParameterSetName = "ProductName")]
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string] $CsvPath,

        [Parameter(ParameterSetName = "ProductName", Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string] $ProductName,

        [Parameter(ParameterSetName = "SkuPartNumber", Mandatory)]
        [string] $SkuPartNumber,

        [Parameter(ParameterSetName = "Guid", Mandatory)]
        [string] $Guid,

        [switch] $Like
    )
    # TODO: the CSV file will be dynamically downloaded once (or on command)
    # the repo will include a copy but it can be dynamically changed or updated by the user
    # TODO: add path check!
    $Delimiter = ","
    $data = Import-Csv -Delimiter "$Delimiter" -Path "$CsvPath"
    
    <#
    the official microsoft CSV has multiple rows that are the plans of
    the entra license product. a single license can have multiple plans.
    the CSV is structured as the following:
    - Product_Display_Name: human-readable name of the product
    - String_Id: internal product name (sku part number)
    - GUID: the license ID (sku ID)
    - Service_Plan_Name: internal plan name (plan sku part number)
    - Service_Plan_Id: the plan id
    - Service_Plans_Included_Friendly_Names: the human-readable name of the plan
    
    the service plans are what each row represents. there is only one guid, but
    multiple plans
    #>

    <#
    TODO: reject ambigious options- in other words if there are multiple GUIDs
    in the search. this is only if -like is used
    #>
    # aliases/shortened names are not supported, too many name conflicts can occur
    # maybe add the ability to set custom aliases?
    $objPropertyName = "Product_Display_Name"
    $licenseValue = $ProductName

    $errorLicenseString = "license"
    
    switch($PSCmdlet.ParameterSetName){
        "SkuPartNumber"{
            $objPropertyName = "String_Id"
            $licenseValue = $SkuPartNumber
            $errorLicenseString = "SKU part number"
        }
        "Guid"{
            $objPropertyName = "GUID"
            $licenseValue = $Guid
            $errorLicenseString = "GUID"
        }
        default{
            break
        }
    }

    # NOTE: all licenses have plans, if there are no plans then the given value is invalid
    $plans = $data | where {$_.$objPropertyName -eq "$licenseValue"}
    if($Like){
        $plans = $data | where {$_.$objPropertyName -like "$licenseValue"}
    }
    if($plans.length -eq 0){
        throw "The $errorLicenseString `"$licenseValue`" does not exist"
    }

    $basePlan = $plans[0]
    $servicePlans = @()

    foreach($plan in $plans){
        $servicePlan = [PSCustomObject]@{
            skuId = $plan.Service_Plan_Id
            displayName = $plan.Service_Plans_Included_Friendly_Names
            skuPartNumber = $plan.Service_Plan_Name
        }

        $servicePlans += $servicePlan
    }

    $licenseObj = [PSCustomObject]@{
        skuId = $basePlan.GUID
        displayName = $basePlan.Product_Display_Name
        skuPartNumber = $basePlan.String_Id
        servicePlans = $servicePlans
    }

    return $licenseObj
}