# Fargate Docker Environment

EC2をDockerホストとして使用し、FargateからリモートでDockerコマンドを実行する環境です。

## アーキテクチャ

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                                  VPC                                         │
│  ┌─────────────────────────────┐      ┌─────────────────────────────────┐   │
│  │      Private Subnet         │      │        Private Subnet           │   │
│  │  ┌───────────────────────┐  │      │  ┌───────────────────────────┐  │   │
│  │  │   Fargate Task        │  │      │  │      EC2 Instance         │  │   │
│  │  │   (Docker Client)     │──┼──────┼──│      (Docker Host)        │  │   │
│  │  │                       │  │      │  │                           │  │   │
│  │  │  DOCKER_HOST=tcp://   │  │      │  │  Docker Daemon :2375      │  │   │
│  │  │  ec2-ip:2375          │  │      │  │                           │  │   │
│  │  └───────────────────────┘  │      │  └───────────────────────────┘  │   │
│  └─────────────────────────────┘      └─────────────────────────────────┘   │
│                                                                              │
│  ┌──────────────────────────────────────────────────────────────────────┐   │
│  │                        VPC Endpoints                                  │   │
│  │   ECR API, ECR DKR, S3, CloudWatch Logs, SSM, SSM Messages           │   │
│  └──────────────────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────────────────┘
                                      │
                                      ▼
                              ┌───────────────┐
                              │      ECR      │
                              │  Repository   │
                              └───────────────┘
```

## 前提条件

- [Terraform](https://www.terraform.io/downloads.html) >= 1.0.0
- [AWS CLI](https://aws.amazon.com/cli/) v2
- [Docker](https://www.docker.com/get-started)
- AWS アカウントと適切な権限
- Session Manager Plugin（ECS Exec用）

### Session Manager Plugin のインストール

```bash
# macOS
brew install --cask session-manager-plugin

# または公式からダウンロード
# https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html
```

## クイックスタート

### 1. 環境変数の設定

```bash
export AWS_PROFILE=your-profile  # または AWS_ACCESS_KEY_ID/AWS_SECRET_ACCESS_KEY
export AWS_REGION=ap-northeast-1
```

### 2. デプロイ

```bash
# スクリプトに実行権限を付与
chmod +x scripts/*.sh

# フルデプロイ（Terraform + Docker イメージビルド + ECS更新）
./scripts/deploy.sh deploy
```

### 3. 動作確認

```bash
# Docker接続テスト
./scripts/test.sh test

# Fargateタスクにシェルで接続
./scripts/test.sh shell

# EC2にSSMで接続
./scripts/test.sh ssm
```

## 詳細な使い方

### Terraform操作

```bash
# 初期化のみ
./scripts/deploy.sh init

# プランのみ
./scripts/deploy.sh plan

# 適用のみ
./scripts/deploy.sh apply

# リソース削除
./scripts/deploy.sh destroy
```

### Docker Client イメージの更新

```bash
# イメージをビルドしてECRにプッシュ
./scripts/deploy.sh build

# ECSサービスを更新
./scripts/deploy.sh update
```

### Fargateからのコンテナビルド

Fargateタスクに接続後:

```bash
# Docker接続テスト
test-docker.sh

# ECRにログイン
ecr-login.sh

# イメージのビルド
docker build -t <ecr-repo-url>:tag .

# イメージのプッシュ
docker push <ecr-repo-url>:tag
```

## カスタマイズ

### 変数の上書き

`terraform/terraform.tfvars` を作成:

```hcl
aws_region        = "ap-northeast-1"
project_name      = "my-project"
environment       = "dev"
ec2_instance_type = "t3.large"
ec2_key_name      = "my-key-pair"  # SSH接続が必要な場合
fargate_cpu       = 512
fargate_memory    = 1024
```

### セキュリティに関する注意

⚠️ **この構成は開発・テスト用です**

本番環境では以下を検討してください：

1. **Docker Daemon の認証**: TLS証明書を使用した認証
2. **ネットワーク分離**: より厳密なセキュリティグループ設定
3. **CodeBuild等のマネージドサービス**: 本番ビルドにはCodeBuildを推奨

## トラブルシューティング

### Docker接続エラー

```bash
# EC2のDockerサービス状態確認
./scripts/test.sh ssm
sudo systemctl status docker
sudo journalctl -u docker -f
```

### ECS Execが失敗する

```bash
# タスクロールの権限確認
aws iam get-role-policy --role-name fargate-docker-ecs-task-role --policy-name fargate-docker-ecs-task-exec-policy

# ECS Exec設定確認
aws ecs describe-services --cluster fargate-docker-cluster --services fargate-docker-docker-client --query 'services[0].enableExecuteCommand'
```

### ECRログインエラー

```bash
# IAMロールの確認
aws sts get-caller-identity

# 手動でECRログイン
aws ecr get-login-password --region ap-northeast-1 | docker login --username AWS --password-stdin <account-id>.dkr.ecr.ap-northeast-1.amazonaws.com
```

## ファイル構成

```
.
├── README.md
├── docker/
│   ├── docker-client/          # Fargate用Docker Clientイメージ
│   │   └── Dockerfile
│   └── sample-app/             # テスト用サンプルアプリ
│       ├── Dockerfile
│       └── app.py
├── scripts/
│   ├── deploy.sh               # デプロイスクリプト
│   └── test.sh                 # テストスクリプト
└── terraform/
    ├── main.tf                 # メイン設定
    ├── variables.tf            # 変数定義
    ├── outputs.tf              # 出力定義
    ├── vpc.tf                  # VPC/ネットワーク
    ├── security_groups.tf      # セキュリティグループ
    ├── ec2.tf                  # EC2 Docker Host
    ├── ecr.tf                  # ECRリポジトリ
    ├── ecs.tf                  # ECS/Fargate
    ├── iam.tf                  # IAMロール
    └── templates/
        └── docker_host_userdata.sh  # EC2初期化スクリプト
```

## コスト概算（東京リージョン）

| リソース | 概算月額 |
|---------|---------|
| EC2 t3.medium | ~$30 |
| NAT Gateway | ~$32 + データ転送 |
| VPC Endpoints (7個) | ~$70 |
| Fargate (256 CPU, 512 MB) | ~$10 |
| ECR | ストレージ量による |

**合計: 約$140~/月** （データ転送・ストレージ除く）

💡 **コスト削減のヒント**: 開発時はEC2を停止、VPCエンドポイントを減らす（NAT Gateway経由にする）

## ライセンス

MIT
