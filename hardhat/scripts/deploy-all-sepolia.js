const { ethers } = require("hardhat");
const fs = require('fs');

async function main() {
  console.log("🚀 开始部署所有合约到Sepolia测试网...");

  // 读取现有地址
  const addressesPath = './contracts-addresses.json';
  let addresses = {};
  
  if (fs.existsSync(addressesPath)) {
    addresses = JSON.parse(fs.readFileSync(addressesPath, 'utf8'));
  }

  const networkName = network.name === 'hardhat' ? 'localhost' : network.name;
  if (!addresses[networkName]) {
    addresses[networkName] = {};
  }

  const [deployer] = await ethers.getSigners();
  console.log("部署账户:", deployer.address);
  console.log("账户余额:", ethers.formatEther(await ethers.provider.getBalance(deployer.address)));

  // 1. 检查ZYToken（应该已经部署）
  console.log("\n=== 1. 检查ZYToken ===");
  if (addresses[networkName].ZYToken) {
    console.log("✅ ZYToken已存在:", addresses[networkName].ZYToken);
  } else {
    console.log("❌ ZYToken未部署，请先部署ZYToken");
    return;
  }

  // 2. 部署TokenExchange
  console.log("\n=== 2. 部署TokenExchange ===");
  if (!addresses[networkName].TokenExchange) {
    console.log("部署TokenExchange合约...");
    const TokenExchange = await ethers.getContractFactory("TokenExchange");
    const tokenExchange = await TokenExchange.deploy(
      addresses[networkName].ZYToken,
      deployer.address
    );
    await tokenExchange.waitForDeployment();
    
    addresses[networkName].TokenExchange = await tokenExchange.getAddress();
    console.log("✅ TokenExchange部署完成:", addresses[networkName].TokenExchange);
  } else {
    console.log("✅ TokenExchange已存在:", addresses[networkName].TokenExchange);
  }

  // 3. 部署CourseContract  
  console.log("\n=== 3. 部署CourseContract ===");
  if (!addresses[networkName].CourseContract) {
    console.log("部署CourseContract合约...");
    const CourseContract = await ethers.getContractFactory("CourseContract");
    const courseContract = await CourseContract.deploy(
      addresses[networkName].ZYToken,
      deployer.address
    );
    await courseContract.waitForDeployment();
    
    addresses[networkName].CourseContract = await courseContract.getAddress();
    console.log("✅ CourseContract部署完成:", addresses[networkName].CourseContract);
  } else {
    console.log("✅ CourseContract已存在:", addresses[networkName].CourseContract);
  }

  // 4. 部署ZYStakingReal
  console.log("\n=== 4. 部署ZYStakingReal ===");
  if (!addresses[networkName].ZYStakingReal) {
    console.log("部署ZYStakingReal合约...");
    const ZYStakingReal = await ethers.getContractFactory("ZYStakingReal");
    const zyStakingReal = await ZYStakingReal.deploy(
      addresses[networkName].ZYToken,
      deployer.address
    );
    await zyStakingReal.waitForDeployment();
    
    addresses[networkName].ZYStakingReal = await zyStakingReal.getAddress();
    console.log("✅ ZYStakingReal部署完成:", addresses[networkName].ZYStakingReal);
    
    // 验证网络配置
    const networkInfo = await zyStakingReal.getNetworkInfo();
    console.log("网络配置:");
    console.log("- 链ID:", networkInfo[0].toString());
    console.log("- 使用真实DeFi:", networkInfo[1]);
    console.log("- Uniswap Router:", networkInfo[3]);
    console.log("- AAVE Pool:", networkInfo[4]);
  } else {
    console.log("✅ ZYStakingReal已存在:", addresses[networkName].ZYStakingReal);
  }

  // 保存地址文件
  fs.writeFileSync(addressesPath, JSON.stringify(addresses, null, 2));
  console.log("\n💾 合约地址已保存到 contracts-addresses.json");

  // 显示部署总结
  console.log("\n🎉 Sepolia部署完成!");
  console.log("=".repeat(50));
  console.log("ZYToken:      ", addresses[networkName].ZYToken);
  console.log("TokenExchange:", addresses[networkName].TokenExchange);
  console.log("CourseContract:", addresses[networkName].CourseContract);
  console.log("ZYStakingReal:", addresses[networkName].ZYStakingReal);
  console.log("=".repeat(50));

  if (networkName === 'sepolia') {
    console.log("\n📝 接下来需要：");
    console.log("1. 给TokenExchange添加ZY流动性（可选）");
    console.log("2. 更新前端配置使用这些新地址");
    console.log("3. 在Sepolia网络测试所有功能");
    console.log("4. ZYStakingReal将使用真实Uniswap和AAVE协议!");
  }
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });