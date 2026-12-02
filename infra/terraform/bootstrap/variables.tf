variable "region" {
  description = "상태 버킷을 만들 AWS 리전"
  type        = string
  default     = "ap-northeast-2"
}

variable "monthly_budget_usd" {
  description = "월 예산(USD). 크레딧을 제외한 실제 사용액 기준으로 알림을 보낸다."
  type        = number
  default     = 20

  validation {
    condition     = var.monthly_budget_usd > 0
    error_message = "monthly_budget_usd는 0보다 커야 한다."
  }
}

variable "budget_alert_emails" {
  description = "예산 알림을 받을 이메일 목록 (terraform.tfvars에 적고 커밋하지 않는다)"
  type        = list(string)

  validation {
    condition     = length(var.budget_alert_emails) > 0
    error_message = "알림 이메일을 하나 이상 지정해야 한다."
  }
}

variable "noncurrent_version_retention_days" {
  description = "상태 파일의 이전 버전을 보관할 일수 (실수로 덮어쓴 상태를 되살리는 기간)"
  type        = number
  default     = 90
}
