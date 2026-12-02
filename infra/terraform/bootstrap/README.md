# Terraform bootstrap: 원격 상태 저장소와 예산 알림

다른 모든 Terraform 스택(`infra/terraform/envs/*`)보다 **먼저 한 번** 적용한다.

| 리소스 | 목적 |
| --- | --- |
| S3 버킷 `ticketrush-tfstate-<계정ID>-<리전>` | 원격 상태 저장. 버전 관리(이전 상태 복구), SSE-S3 암호화, 퍼블릭 차단, HTTPS 강제, 이전 버전 90일 후 삭제 |
| AWS Budgets `ticketrush-monthly` | 월 예산 알림. **크레딧 제외** 실제 사용액 50·80·100% 및 예상 100% 초과 시 이메일 |

## 왜 이렇게 했나

- **상태를 S3에 두는 이유:** 상태 파일은 "코드와 실제 리소스의 대응표"다. 로컬에만 있으면 PC를 잃었을 때 인프라를 관리할 수 없고,
  GitHub Actions 같은 다른 실행 환경과 공유할 수 없다.
- **잠금은 DynamoDB 대신 S3 네이티브 잠금(`use_lockfile = true`):** Terraform 1.10부터 S3 조건부 쓰기로 `.tflock` 파일을 만들어
  동시 실행을 막는다. DynamoDB 테이블 방식은 1.11부터 지원 중단(deprecated) 예고가 되어 있고, 테이블을 하나 더 관리할 필요가 없다.
- **bootstrap 자신의 상태는 로컬:** 이 스택이 버킷을 만들기 때문에 자기 상태를 그 버킷에 둘 수 없다(닭과 달걀). 리소스가 적고
  잃어도 `terraform import`로 복구할 수 있어 로컬로 둔다.
- **예산은 크레딧 제외 기준:** 크레딧이 비용을 상쇄하면 크레딧 포함 금액은 0에 가까워 알림이 오지 않는다. Budgets 데이터는 하루
  몇 차례 갱신되므로 알림은 수 시간 늦을 수 있다. 실시간 차단 장치가 아니라 "잊고 켜 둔 리소스"를 잡는 안전망이다.

## 적용

필요: Terraform 1.10 이상, AWS CLI v2, 관리자 권한 프로파일(루트 계정 사용 금지)

```powershell
cd $HOME\Desktop\ticketrush\infra\terraform\bootstrap
$env:AWS_PROFILE = "ticketrush"
aws sts get-caller-identity          # Arn이 :root 이면 중단

Copy-Item terraform.tfvars.example terraform.tfvars   # 이메일 수정 (커밋 금지)
terraform init
terraform plan -out bootstrap.tfplan
terraform apply bootstrap.tfplan
terraform output state_bucket_name   # envs/aws의 backend 설정에 사용
```

적용 후 AWS가 보내는 **"AWS Notification - Subscription Confirmation"** 메일은 없다(Budgets 이메일은 확인 절차 없음).
콘솔 Billing → Budgets에서 `ticketrush-monthly`의 알림 수신자를 확인한다.

## 비용

| 리소스 | 비용 |
| --- | --- |
| S3 상태 버킷 | 상태 파일 수십 KB 수준. 월 $0.01 미만 (추정) |
| AWS Budgets | 계정당 예산 2개까지 무료 (알림 포함) |

## 지우기

상태 버킷에는 `prevent_destroy`가 걸려 있다. **다른 스택을 모두 destroy한 뒤에만** 지운다.

1. `infra/terraform/envs/*`를 모두 `terraform destroy`
2. `state_bucket.tf`에서 `prevent_destroy = true`를 `false`로 바꾼다 (커밋하지 않는 임시 변경)
3. 버킷의 모든 객체 버전 삭제: 콘솔에서 버킷 → "비우기"
4. `terraform destroy`

## 상태를 잃었을 때

로컬 `terraform.tfstate`를 잃어도 리소스는 남아 있다. 같은 변수로 `terraform init` 후 import한다.

```powershell
$bucket = "ticketrush-tfstate-<계정ID>-ap-northeast-2"
terraform import aws_s3_bucket.tfstate $bucket
terraform import aws_s3_bucket_versioning.tfstate $bucket
terraform import aws_s3_bucket_server_side_encryption_configuration.tfstate $bucket
terraform import aws_s3_bucket_public_access_block.tfstate $bucket
terraform import aws_s3_bucket_ownership_controls.tfstate $bucket
terraform import aws_s3_bucket_lifecycle_configuration.tfstate $bucket
terraform import aws_s3_bucket_policy.tfstate $bucket
terraform import aws_budgets_budget.monthly "<계정ID>:ticketrush-monthly"
```
