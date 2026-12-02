output "state_bucket_name" {
  description = "다른 스택의 backend \"s3\" 블록에 넣을 상태 버킷 이름"
  value       = aws_s3_bucket.tfstate.bucket
}

output "region" {
  description = "상태 버킷 리전"
  value       = var.region
}

output "budget_name" {
  description = "월 예산 이름"
  value       = aws_budgets_budget.monthly.name
}
