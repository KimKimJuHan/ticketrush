# 월 예산 알림. 크레딧이 비용을 상쇄하면 "크레딧 포함" 금액은 0에 가까워 알림이 오지 않는다.
# 그래서 include_credit = false 로 크레딧을 빼기 전의 실제 사용액을 기준으로 삼는다.
# 참고: Budgets 데이터는 하루에 몇 번만 갱신되어 알림이 수 시간 늦을 수 있다. 실시간 차단 장치가 아니다.
resource "aws_budgets_budget" "monthly" {
  name         = "ticketrush-monthly"
  budget_type  = "COST"
  limit_amount = format("%.2f", var.monthly_budget_usd)
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  cost_types {
    include_credit  = false
    include_refund  = false
    include_support = true
    include_tax     = true
  }

  # 실제 사용액 50%, 80%, 100% 도달 시 알림
  dynamic "notification" {
    for_each = [50, 80, 100]

    content {
      comparison_operator        = "GREATER_THAN"
      threshold                  = notification.value
      threshold_type             = "PERCENTAGE"
      notification_type          = "ACTUAL"
      subscriber_email_addresses = var.budget_alert_emails
    }
  }

  # 이번 달 예상 사용액이 예산을 넘을 것으로 보이면 미리 알림
  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "FORECASTED"
    subscriber_email_addresses = var.budget_alert_emails
  }
}
