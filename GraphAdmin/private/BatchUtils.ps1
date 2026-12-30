function New-BatchRequestCollection{
    <#
        .DESCRIPTION
            Creates a collection of batch requests.

            It takes any object of collections and groups them into 20 per
            item in the collection.

            It is not responsible for creating the data that is used in a batch request.
        
        .PARAMETER Collection
            A collection of any type and groups them for a collection of items used
            in a batch request.
    #>
    param(
        [Parameter(Mandatory)]
        [object[]] $Collection
    )

    $maxRequestNumber = 20
    $requestLoopCount = [math]::Ceiling($Collection.length / $maxRequestNumber)

    $batchRequests = @()

    $startIndex = 0
    $endIndex = 19
    
    # when added to either indexes:
    #   startIndex: skips index 19, starting on the next element after 
    #   endIndex: nothing notable
    $addIndex = 20

    for($i = 0; $i -lt $requestLoopCount; $i++){
        $req = @{
            requests = @()
        }

        # technically not required in powershell since the end index is truncated,
        # but just for safety purposes and matches programming languages (out of bounds error)
        if($endIndex -gt $Collection.length - 1){
            $endIndex = $Collection.length - 1
        }

        foreach($item in $collection[$startIndex..$endIndex]){
            $req["requests"] += $item
        }
        
        # new start index skips the previous end index
        # end index does not need any changes as it is already $maxRequestNumber - 1
        # and 0-indexed arrays
        $startIndex += $addIndex
        $endIndex += $addIndex

        $batchRequests += $req
    }

    return $batchRequests
}

function Invoke-Batch{
    <#
        .DESCRIPTION    
            Invokes Graph batch requests. 
            
            It returns a collection of the JSON responses for each item 
            from all the given batch requests.

        .PARAMETER Requests
            A collection of HashTable objects with each object being a valid
            batch JSON body.
        
        .OUTPUTS
            HashTable[]
    #>
    param(
        [Parameter(Mandatory)]
        [HashTable[]] $Requests
    )

    $BatchUrl = 'https://graph.microsoft.com/v1.0/$batch'

    $responses = @()

    foreach($req in $Requests){
        $response = Invoke-MgGraphRequest `
            -Method "POST" `
            -Uri "$BatchUrl" `
            -Body ($req | ConvertTo-Json -Depth 100)
        
        $responses += $response["responses"]
    }

    return $responses
}

function ConvertFrom-BatchResponse{
    <#
        .DESCRIPTION
            Converts a batch response into a PSCustomObject of successful and failed responses
            collection.

            The successful response structure:
                - Id (ID of the request for the response)
                - Status (request HTTP status code)
                - Body (Return value of the request)
            
            The error response structure:
                - Id (ID of the request for the response)
                - Status (request HTTP status code)
                - ErrorCode
                - ErrorMessage
                - ErrorInfo (metadata info of the error)

        .OUTPUTS
            System.Management.Automation.PSCustomObject

        .PARAMETER BatchResponse
            The collection of responses from the batch request. This would be the
            "responses" array from the batch response.

            Each response of the batch response is expected to have the following structure,
            depending on if the response is successful or had failed:
                - Responses
                    - id
                    - status
                    - body
                - Errors
                    - id
                    - status
                    - body
                        - error
                            - code
                            - message
                            - innerError
                                - date
                                - request-id
                                - client-request-id
        
        .PARAMETER SuccessCodes
            An integer collection that indicates a response that is successful.

            By default the collection includes the status code 200.
    #>
    param(
        [Parameter(Mandatory)]
        [object[]] $BatchResponse,

        [ValidateNotNullOrEmpty()]
        [int[]] $SuccessCodes = @(200)
    )

    $batchRes = [PSCustomObject]@{
        Responses = @()
        Errors = @()
    }

    # TODO: validate batch response structure

    foreach($res in $batchResponse){
        if($res.Status -in $SuccessCodes){
            $responseObj = [PSCustomObject]@{
                Id = $res.Id
                Status = $res.Status
                Body = $res.Body
            }

            $batchRes.Responses += $responseObj
        }else{
            $errBody = $res.Body.Error

            $errorObj = [PSCustomObject]@{
                Id = $res.Id
                Status = $res.Status
                ErrorCode = $errBody.Code
                ErrorMessage = $errBody.Message
                ErrorInfo = $errBody.innerError
            }

            $batchRes.Errors += $errorObj
        }
    }

    return $batchRes
}