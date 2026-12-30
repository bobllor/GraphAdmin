Describe "ConvertFrom-BatchResponse"{
    BeforeAll {
        $File = "BatchUtils.ps1"
        Split-Path -Path "$PSScriptRoot" -Parent | `
            Join-Path -ChildPath "GraphAdmin\private\$File" | `
            Get-ChildItem | % { . $_.FullName }
        
        $CurrDate = Get-Date -Format "yyyy-MM-ddTHH:mm:ss"

        function ConvertFrom-BatchResponseSuccess{
            $responses = @(
                [PSCustomObject]@{
                    Id = "1234"
                    Status = 200
                    Headers = [PSCustomObject]@{}
                    Body = [PSCustomObject]@{
                        Value = @(
                            [PSCustomObject]@{
                                Id = "10923"
                                displayName = "Test Name"
                            }
                        )
                    }
                },
                [PSCustomObject]@{
                    Id = "5678"
                    Status = 204
                    Headers = [PSCustomObject]@{}
                    Body = [PSCustomObject]@{
                        Value = @(
                            [PSCustomObject]@{
                                Id = "63210"
                                displayName = "Value"
                            }
                        )
                    }
                }
            )

            ConvertFrom-BatchResponse -BatchResponse $responses -SuccessCodes @(200, 204)
        }

        function ConvertFrom-BatchResponseError{
            $responses = @(
                [PSCustomObject]@{
                    Id = "1234"
                    Status = 400
                    Headers = [PSCustomObject]@{}
                    Body = [PSCustomObject]@{
                        Error = [PSCustomObject]@{
                            Code = "ERROR_TEST"
                            Message = "Bad data"
                            InnerError = @{
                                "date" = $CurrDate
                                "request-id" = "12345"
                                "client-request-id" = "09123"
                            }
                        }
                    }
                },
                [PSCustomObject]@{
                    Id = "1234"
                    Status = 401
                    Headers = [PSCustomObject]@{}
                    Body = [PSCustomObject]@{
                        Error = [PSCustomObject]@{
                            Code = "ERROR_TEST"
                            Message = "Unauthorized"
                            InnerError = @{
                                "date" = $CurrDate
                                "request-id" = "12345"
                                "client-request-id" = "09123"
                            }
                        }
                    }
                }
            )

            return ConvertFrom-BatchResponse -BatchResponse $responses
        }
    }

    It "Batch response success"{
        $res = ConvertFrom-BatchResponseSuccess
        $bodyValues = @("Test Name", "Value")

        $res.Responses.length | Should-Be 2

        $res.Responses.Value.displayName | Should-ContainCollection $bodyValues
    }

    It "Batch response errors"{
        $res = ConvertFrom-BatchResponseError
        $statusErrors = @(400, 401)
        $errorMsgs = @("Bad data", "Unauthorized")

        $res.Errors.length | Should-Be 2
        $res.Errors.Status | Should-ContainCollection $statusErrors
        $res.Errors.ErrorMessage | Should-ContainCollection $errorMsgs
    }
}

Describe "New-BatchRequestCollection"{
    BeforeAll{
        $File = "BatchUtils.ps1"
        Split-Path -Path "$PSScriptRoot" -Parent | `
            Join-Path -ChildPath "GraphAdmin\private\$File" | `
            Get-ChildItem | % { . $_.FullName }
        
        function New-BatchRequestCollectionTest{
            $collection = @()
            $CollLength = 40

            for($i = 0; $i -lt $CollLength; $i++){
                $collection += "$i"
            }

            $batchRequests = New-BatchRequestCollection -Collection $collection

            return $batchRequests
        }
    }

    It "Batch request collection build"{
        $coll = New-BatchRequestCollectionTest
        $ExpectedReqLength = 2
        $ExpectedCollLength = 20

        $coll.length | Should-Be $ExpectedReqLength
        $coll[0].requests.length | Should-Be $ExpectedCollLength
        $coll[1].requests.length | Should-Be $ExpectedCollLength
    }
}