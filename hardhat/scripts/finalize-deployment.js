const { ethers } = require("hardhat");
const fs = require('fs');

async function main() {
  console.log("🎯 完成最终部署和配置...");

  // 最新部署的地址 (从终端输出)
  const finalAddresses = {
    ZYToken: "0x2a56aC08e920658d1236d3E1EA03B863a3082661",
    TokenExchange: "0xe99b996cDD5cd1a0fd19fB96EaFD78bC9Ea7C651", // 新部署
    ZYStakingFinal: "0x653E9989B756e78a4D20a248576E8860Bd50E733", // 新部署
    CourseContract: "0xc7bc0c27919A733Ebf796f37cFC1114b0BB103d9"
  };

  const [deployer] = await ethers.getSigners();
  console.log("部署者地址:", deployer.address);

  // 给新的TokenExchange添加流动性
  console.log("\n💰 添加TokenExchange流动性...");
  const zyToken = await ethers.getContractAt("ZYToken", finalAddresses.ZYToken);
  
  try {
    const addLiquidityTx = await zyToken.transfer(finalAddresses.TokenExchange, ethers.parseEther("20000"));
    await addLiquidityTx.wait();
    console.log("✅ 已向新TokenExchange转入2万ZY");
  } catch (error) {
    console.log("⚠️  流动性添加可能已完成或出错:", error.message);
  }

  // 检查余额
  const exchangeBalance = await zyToken.balanceOf(finalAddresses.TokenExchange);
  console.log("TokenExchange ZY余额:", ethers.formatEther(exchangeBalance));

  // 更新地址文件
  const addresses = JSON.parse(fs.readFileSync('./contracts-addresses.json', 'utf8'));
  
  const updatedAddresses = {
    ...addresses,
    sepolia: {
      ...finalAddresses,
      // 备份旧地址
      old: {
        TokenExchange: addresses.sepolia?.TokenExchange,
        ZYStaking: addresses.sepolia?.ZYStakingReal,
        ZYStakingOracle: addresses.sepolia?.ZYStakingOracle
      }
    }
  };

  fs.writeFileSync('./contracts-addresses.json', JSON.stringify(updatedAddresses, null, 2));
  console.log("✅ 地址文件已更新");

  console.log("\n📋 最终合约地址:");
  console.log("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━");
  Object.entries(finalAddresses).forEach(([name, address]) => {
    console.log(`${name}: ${address}`);
  });
  console.log("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━");
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error("❌ 完成配置失败:", error);
    process.exit(1);
  });