function Get-CsvEntraLicense{
    <#
        .DESCRIPTION
            Retrieves an Entra ID license and its service plans.
        
        .OUTPUTS
            System.Management.Automation.PSCustomObject
        
        .NOTES
            The function will throw errors, they must be caught.
    #>
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string] $CsvPath,
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string] $ProductName
    )
    # TODO: the CSV file will be dynamically downloaded once (or on command)
    # the repo will include a copy but it can be dynamically changed or updated by the user
    # TODO: add path check!
    $data = Import-Csv -Delimiter "," -Path "$CsvPath"
    
    <#
        the official microsoft CSV has multiple rows that are the plans of
        the entra license product. a single license can have multiple plans.
        the CSV is structured as the following:
        - Product_Display_Name: human-readable name of the product
        - String_Id: internal product name (sku name)
        - GUID: the license ID (sku ID)
        - Service_Plan_Name: internal plan name
        - Service_Plan_Id: the plan id
        - Service_Plans_Included_Friendly_Names: the human-readable name of the plan
        
        the service plans are what each row represents. there is only one guid, but
        multiple plans
    #>

    <#
        TODO: add support for the following
            - product name
            - sku id/guid
            - sku name/internal name
            - use of -like instead of -eq

        TODO: reject ambigious options- in other words if there are multiple GUIDs
        in the search. this is only if -like is used
    #>
    # aliases/shortened names are not supported, too many name conflicts can occur
    # maybe add the ability to set custom aliases?
    # NOTE: all licenses have plans, if there are no plans then the license is invalid
    $plans = $data | where {$_.Product_Display_Name -eq "$ProductName"}
    if($plans.length -eq 0){
        throw "License `"$ProductName`" is not found"
    }

    $basePlan = $plans[0]
    $servicePlans = @()

    foreach($plan in $plans){
        $servicePlan = [PSCustomObject]@{
            skuId = $plan.Service_Plan_Id
            displayName = $plan.Service_Plans_Included_Friendly_Names
            propertyName = $plan.Service_Plan_Name
        }

        $servicePlans += $servicePlan
    }

    $licenseObj = [PSCustomObject]@{
        skuId = $basePlan.GUID
        displayName = $basePlan.Product_Display_Name
        propertyName = $basePlan.String_Id
        servicePlans = $servicePlans
    }

    return $licenseObj
}