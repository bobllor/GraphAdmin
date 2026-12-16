function Get-GAEntraUser{
    <#
        .SYNOPSIS
            Retrieves active or deleted users from Entra ID.

        .DESCRIPTION
            Retrieves users from the directory that the Graph is authenticated with.
            It supports retrieving both active users and deleted users.

            It uses identifiers with a filter to search for the users. 
            The filter searches for an exact match to the identifiers.

            The Microsoft Graph SDK must be installed prior to running.
            If the current session is not connected to Microsoft Graph, it will prompt for
            delegated access.
        
        .OUTPUTS
            Microsoft.Graph.PowerShell.Models.MicrosoftGraphUser
        
        .PARAMETER Identifier
            A collection of string identifiers used to match the filter query to retrieve an array of users.
            All identifiers are matched to the exact values given.

            All identifiers must be the same type. If mixed identifiers are used, they will be ignored based
            on the $Filter value.
        
        .PARAMETER Directory
            The directory to look in, either active users or deleted users.

            The following values are valid:
                - Active
                - Deleted
            
            By default it will search in the Active users directory.
        
        .PARAMETER Filter
            The filter to use to search for the user.

            The following values are valid:
                - UPN
                - Mail
                - Name
                - ObjectID
            
            By default UPN is used.
        
        .EXAMPLE
            Get-GAEntraUser -Identifier "user1@contoso.com" -Filter UPN
            Searches for a user (user1) in the active directory.
        
        .EXAMPLE
            Get-GAEntraUser -Identifier "user1@contoso.com","user2@contoso.com" -Filter UPN
            Searches for two users (user1, user2) in the active directory.
        
        .EXAMPLE
            Get-GAEntraUser -Identifier "<UUID>","<UUID>" -Filter ObjectID -Directory Deleted
            Searches for two users based on their object ID in the deleted directory.

        .NOTES
            Author: Tri Nguyen
            Date: October 27th, 2026 
    #>

    [CmdletBinding(PositionalBinding=$false)]
    param(
        [ValidateSet("Active", "Deleted")]
        [string] $Directory = "Active",
        [ValidateSet("UPN", "Mail", "Name", "ObjectID")]
        [string] $Filter = "UPN",
        [Parameter(Mandatory)]
        [string[]] $Identifier
    )

    <# FUNCTIONS #>
    # Retrieves a user or users from either directory.
    # It returns a user object or an array of user objects, depending if a single identifier
    # or identifiers are used.
    function Get-User{
        param(
            [bool] $Active,
            [string] $Filter,
            [string[]] $Objs
        )

        $getUser = "Get-MgUser"
        if(-not ($Active)){
            $getUser = "Get-MgDirectoryDeletedUser"
        }

        # microsoft graph only allows maximum of 15 users per command
        $maxUsers = 15
        $loopCount = [math]::ceiling($Objs.length / $maxUsers)

        $start = 0
        $end = 14
        $addCount = 14

        # add single quotes to prepare them for the filter query
        # required due to potential spaces in the given objects
        $quoteObjs = @()
        foreach($item in $Objs){
            $quoteObjs += "'$item'"
        }

        $users = @()

        for($i = 0; $i -lt $loopCount; $i++){
            $filterStr = $quoteObjs[$start..$end] -join ","

            $users += iex "$getUser -filter `"$Filter in ($filterStr)`""

            # have to add a 1 to exclude the last value
            # from the next loop in the next loop
            $start += $addCount + 1
            $end += $addCount
        }

        return $users
    }

    <# MAIN #>
    $privatePath = Split-Path -Path "$PSScriptRoot" -Parent | Split-Path -Parent | Join-Path -ChildPath "private"
    get-childitem -path "$privatePath\*.ps1" | % { . $_.FullName }

    if(-not (Test-MgAuthentication)){
        write-error "$AuthError"
        return
    }

    $isActiveUserDir = $true
    if($Directory -like "deleted"){
        $isActiveUserDir = $false
    }

    # used for the actual filter text in the command
    $filterType = "userPrincipalName"

    switch($Filter){
        "upn"{
            break
        }
        "mail"{
            $filterType = "mail"
            break
        }
        "name"{
            $filterType = "displayName"
            break
        }
        "objectid"{
            $filterType = "id"
            break
        }
        default{
            write-host "Invalid filter value: $Filter"
            write-host "Valid values: UPN, Mail, Name, ObjectID"
            exit 1
        }
    }

    if(-not (get-mgcontext)){
        try{
            write-host "Session is not authenticated" -foregroundcolor yellow
            write-host "Authenticating session to Microsoft Graph..." -foregroundcolor yellow

            connect-mggraph -nowelcome -clienttimeout 300

            write-host "Session authenticated" -foregroundcolor green
        }catch{
            $msg = $_.exception.message
            $err = $_ | Out-String

            write-host $msg
            write-host $err

            exit 1
        }
    }

    return Get-User $isActiveUserDir $filterType $Identifier
}