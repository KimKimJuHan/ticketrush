terraform {
  # S3 네이티브 상태 잠금(use_lockfile)은 1.10부터 지원한다. 이후 envs/aws가 이 버킷을 쓴다.
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # bootstrap 자신의 상태는 로컬에 둔다(이 스택이 원격 상태 버킷을 만들기 때문).
  # terraform.tfstate는 .gitignore로 제외된다. 잃어버리면 README의 "상태를 잃었을 때" 절차로 import한다.
}

provider "aws" {
  region = var.region

  # 자격 증명은 코드에 넣지 않는다. 실행 전에 $env:AWS_PROFILE 로 프로파일을 지정한다.
  default_tags {
    tags = {
      Project   = "ticketrush"
      Stack     = "bootstrap"
      ManagedBy = "terraform"
    }
  }
}
