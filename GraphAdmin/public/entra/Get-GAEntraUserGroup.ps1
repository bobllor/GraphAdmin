function Get-GAEntraGroup{
    <#
        .SYNOPSIS
            Retrieves the group information of a user. 

        .DESCRIPTION
            Retrieves the group information of a user. It supports UPN, object IDs, 
            and MicrosoftGraphUser collections.

            For a detailed output, it is recommended to use MicrosoftGraphUser.
        
        .OUTPUTS
            System.Management.Automation.PSCustomObject
            Returns an object containing Users and FailedUsers, if any.

        .PARAMETER Upn
            A collection of user principal name strings.
        
        .PARAMETER ObjectId
            A collection of user object ID strings.

            This is not recommended due to lack of info in the output for users and their
            associated groups.

        .PARAMETER User
            A collection of MicrosoftGraphUser objects.

        .NOTES
            Author: Tri Nguyen
            Date: December 11th, 2026
    #>

    [CmdletBinding(DefaultParameterSetName = "Upn")]
    param(
        [Parameter(ParameterSetName = "Upn", Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string[]] $Upn,

        [Parameter(ParameterSetName = "ObjectId")]
        [ValidateNotNullOrEmpty()]
        [string[]] $ObjectId,

        [Parameter(ParameterSetName = "GraphUser")]
        [PsTypeName('Microsoft.Graph.PowerShell.Models.MicrosoftGraphUser')]
        [ValidateNotNullOrEmpty()]
        [object[]] $User
    )

    $privatePath = Split-Path -Path "$PSScriptRoot" -Parent | Split-Path -Parent | Join-Path -ChildPath "private"
    get-childitem -path "$privatePath\*.ps1" | % { . $_.FullName }

    if(-not (Test-MgAuthentication)){
        write-error "$AuthError"
        return
    }

    $isMicrosoftGraphUser = $false
    if($PSCmdlet.ParameterSetName -eq "GraphUser"){
        $isMicrosoftGraphUser = $true
    }

    $batchUrl = 'https://graph.microsoft.com/v1.0/$batch'
    $apiType = "memberOf"

    $collection = $null
    switch($PSCmdlet.ParameterSetName){
        "Upn"{
            $collection = $Upn
            break
        }
        "GraphUser"{
            $collection = $User
            break
        }
        "ObjectId"{
            $collection = $ObjectId
            break
        }
        default{
            break
        }
    }

    # used to map users to a UUID for final processing
    $uuidUserMap = @{}
    $requests = @()

    foreach($item in $collection){
        $id = (new-guid).guid

        <# used for final output #>
        $userId = $null
        $userProfile = [PSCustomObject]@{
            UserPrincipalName = $null
            DisplayName = $null
            Id = $null
        }

        if($isMicrosoftGraphUser){
            $userId = $item.Id

            $userProfile.UserPrincipalName = $item.UserPrincipalName
            $userProfile.DisplayName = $item.DisplayName
            $userProfile.Id = $item.Id
        }else{
            $userId = $item

            if($PSCmdlet.ParameterSetName -eq "UPN"){
                $userProfile.UserPrincipalName = $item
            }else{
                $userProfile.Id = $item
            }
        }

        <# main API data #>
        $requestBody = @{
            id = "$id"
            method = "GET"
            url = "/users/$userId/$apiType"
        }

        $uuidUserMap[$id] = $userProfile

        $requests += $requestBody
    }

    $requestsToInvoke = Create-BatchRequestCollection -Collection $requests
    $responses = Invoke-Batch -Requests $requestsToInvoke

    $groupObject = [PSCustomObject]@{
        Users = @()
        FailedUsers = @()
    }

    foreach($response in $responses){
        $statusCode = $response["status"]
        # automatically an object
        $body = $response["body"]
        $responseId = $response["id"]

        if($StatusCode -eq 200){
            $obj = [PSCustomObject]@{
                User = $null
                Groups = @()
            }

            if($uuidUserMap.ContainsKey($responseId)){
                $obj.User = $uuidUserMap[$responseId]
            }

            # array of objects of groups
            $groupData = $body["value"]

            $obj.Groups += $groupData | foreach {
                    [PSCustomObject]@{
                        DisplayName = $_.displayName
                        Id = $_.id
                    }
                }

            $groupObject.Users += $obj
        }else{
            $errorBody = $body["error"]

            $errorCode = $errorBody["code"]
            $message = $errorBody["message"]

            $failedObj = [PSCustomObject]@{
                StatusCode = $statusCode
                ErrorCode = $errorCode
                ErrorMessage = $message
            }

            $groupObject.FailedUsers += $failedObj
        }
    }

    return $groupObject
}