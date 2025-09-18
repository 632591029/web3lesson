# Web3 Lesson - Smart Contract Learning Platform

一个完整的Web3学习项目，包含智能合约开发、部署和测试的最佳实践示例。

## 🎯 项目简介

这个项目是一个Web3学习平台，专门用于学习和实践智能合约开发。包含了多个实用的智能合约示例，从基础的代币合约到复杂的质押和交换合约。

## 🏗️ 项目结构

```
web3lesson/
├── frontend/              # 前端应用（如果有）
└── hardhat/              # Hardhat智能合约项目
    ├── contracts/        # 智能合约源代码
    │   ├── CourseContract.sol    # 课程合约
    │   ├── TokenExchange.sol     # 代币交换合约
    │   ├── ZYStakingFinal.sol   # 质押合约
    │   └── ZYToken.sol          # ERC20代币合约
    ├── scripts/          # 部署和交互脚本
    ├── test/            # 合约测试文件
    ├── hardhat.config.js # Hardhat配置
    └── package.json     # 项目依赖
```

## 📚 智能合约说明

### 1. ZYToken.sol
- **功能**: 基于OpenZeppelin的ERC20代币合约
- **特性**: 标准ERC20功能，可用于质押和交换

### 2. ZYStakingFinal.sol
- **功能**: 代币质押挖矿合约
- **特性**: 
  - 支持用户质押ZY代币获得奖励
  - 灵活的奖励机制
  - 安全的提取功能

### 3. TokenExchange.sol
- **功能**: 代币交换合约
- **特性**: 
  - 支持不同代币之间的交换
  - 自动化价格机制
  - 流动性管理

### 4. CourseContract.sol
- **功能**: 课程管理合约
- **特性**: 
  - 课程注册和管理
  - 学习进度跟踪
  - 证书发放机制

## 🚀 快速开始

### 环境要求

- Node.js >= 16.0.0
- npm 或 yarn
- Git

### 安装步骤

1. **克隆项目**
```bash
git clone https://github.com/632591029/web3lesson.git
cd web3lesson/hardhat
```

2. **安装依赖**
```bash
npm install
```

3. **环境配置**
```bash
cp .env.example .env
# 编辑 .env 文件，配置网络和私钥
```

4. **编译合约**
```bash
npx hardhat compile
```

5. **运行测试**
```bash
npx hardhat test
```

6. **部署合约**
```bash
# 部署到本地网络
npx hardhat run scripts/deploy.js --network localhost

# 部署到测试网络
npx hardhat run scripts/deploy.js --network sepolia
```

## 🛠️ 开发指南

### 环境变量配置

在 `.env` 文件中配置以下变量：

```bash
# 网络配置
INFURA_PROJECT_ID=your_infura_project_id
ALCHEMY_API_KEY=your_alchemy_api_key

# 私钥配置 (测试用)
PRIVATE_KEY=your_private_key

# 合约验证
ETHERSCAN_API_KEY=your_etherscan_api_key
```

### 可用命令

```bash
# 编译合约
npm run compile

# 运行测试
npm run test

# 部署合约
npm run deploy

# 验证合约
npm run verify

# 启动本地节点
npm run node
```

### 测试网络

项目配置了以下测试网络：
- **Sepolia**: ETH测试网络
- **Mumbai**: Polygon测试网络
- **BSC Testnet**: BSC测试网络

## 📝 学习路径

1. **基础学习**
   - 了解Solidity语法
   - 学习ERC20代币标准
   - 掌握Hardhat开发框架

2. **实践项目**
   - 部署ZYToken合约
   - 实现质押功能
   - 测试代币交换

3. **进阶开发**
   - 合约安全最佳实践
   - 气体优化技巧
   - 复杂DeFi协议开发

## 🔧 故障排除

### 常见问题

1. **编译错误**
   - 检查Solidity版本兼容性
   - 确保所有依赖都已安装

2. **网络连接问题**
   - 验证网络配置
   - 检查API密钥是否正确

3. **部署失败**
   - 确保账户有足够的测试代币
   - 检查gas limit设置

## 📄 许可证

MIT License

## 🤝 贡献

欢迎提交Issue和Pull Request！

## 📞 联系方式

如有问题，请通过GitHub Issues联系。

---

**注意**: 这是一个学习项目，请勿在主网上使用测试代币。生产环境部署前请进行充分的安全审计。