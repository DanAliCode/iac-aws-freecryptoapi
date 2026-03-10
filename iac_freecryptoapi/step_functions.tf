resource "aws_sfn_state_machine" "crypto_pipeline" {
    name = "CryptoPipelineOrchestrator"
    role_arn = aws_iam_role.step_functions_role.arn

    definition = jsonencode({
        Comment = "Orquestrador de Ingestao e Transformacao de Dados de Criptomoedas"
        StartAt = "IdentificarTipoArquivo"
        States = {
            IdentificarTipoArquivo = {
                Type = "Choice"
                Choices = [
                    {
                        Variable = "$.detail.object.key"
                        StringMatches = "*market_data/*"
                        Next = "ProcessarMarketData"
                    },
                    {
                        Variable = "$.detail.object.key"
                        StringMatches = "*list_crypto/latest_list.json"
                        Next = "ProcessarLista"
                    }
                ],
                Default = "IgnorarArquivoSilenciosamente"
            },
            ProcessarMarketData = {
                Type = "Task"
                Resource = aws_lambda_function.transfomer_lambda.arn
                Next = "AtualizarCatalogo"
            },
            ProcessarLista = {
                Type = "Task"
                Resource = aws_lambda_function.transfomer_lambda.arn
                Next = "AtualizarCatalogo"
            },
            AtualizarCatalogo = {
                Type = "Task"
                Parameters = {
                    Name = "crypto_silver_crawler"
                }
                Resource = "arn:aws:states:::aws-sdk:glue:startCrawler"
                Catch = [
                    {
                        ErrorEquals = ["Glue.CrawlerRunningException"]
                        Next = "FinalizarComSucesso"
                    }
                ]
                Next = "FinalizarComSucesso"
            },

            # ArquivoDesconecido = {
            #     Type = "Succeed"
            #     Error = "ErroTipoArquivo"
            #     Cause = "O arquivo recebido nao corresponde a nenhum tipo conhecido"
            # },
            IgnorarArquivoSilenciosamente = {
                Type = "Succeed"
                Comment = "Arquivo nao relevante, ignorado sem acao"
            },

            FinalizarComSucesso = {
                Type = "Succeed"
            }
        }
    })

}



