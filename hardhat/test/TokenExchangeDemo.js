const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("TokenExchange 流动性演示", function () {
    let zyToken, exchange, owner, user;

    beforeEach(async function () {
        [owner, user] = await ethers.getSigners();
        
        // 部署 ZY Token
        const ZYToken = await ethers.getContractFactory("zytoken");
        zyToken = await ZYToken.deploy();
        
        // 部署兑换合约
        const TokenExchange = await ethers.getContractFactory("TokenExchange");
        exchange = await TokenExchange.deploy(zyToken.target, owner.address);
    });

    it("❌ 没有流动性时，用户无法购买", async function () {
        // 合约刚部署，没有任何 token
        const contractBalance = await zyToken.balanceOf(exchange.target);
        console.log("合约 token 余额:", contractBalance.toString()); // 0
        
        // 用户尝试用 1 ETH 购买 token
        await expect(
            exchange.connect(user).buyTokens({ value: ethers.parseEther("1") })
        ).to.be.revertedWith("Insufficient tokens in contract");
        
        console.log("❌ 购买失败：合约没有足够的 token");
    });

    it("✅ 添加流动性后，用户可以购买", async function () {
        // 1. 拥有者添加流动性
        const liquidityAmount = ethers.parseUnits("1000000", 18); // 100万个token
        
        await zyToken.approve(exchange.target, liquidityAmount);
        await exchange.fundContract(liquidityAmount);
        
        const contractBalance = await zyToken.balanceOf(exchange.target);
        console.log("添加流动性后，合约 token 余额:", ethers.formatUnits(contractBalance, 18));
        
        // 2. 用户现在可以购买了
        const ethAmount = ethers.parseEther("1"); // 1 ETH
        const expectedTokens = ethers.parseUnits("4000", 18); // 4000 tokens
        
        await exchange.connect(user).buyTokens({ value: ethAmount });
        
        // 3. 检查用户余额
        const userBalance = await zyToken.balanceOf(user.address);
        console.log("用户获得 token:", ethers.formatUnits(userBalance, 18));
        
        expect(userBalance).to.equal(expectedTokens);
        console.log("✅ 购买成功！");
    });

    it("📊 多个用户购买，流动性逐渐减少", async function () {
        // 添加初始流动性
        const initialLiquidity = ethers.parseUnits("10000", 18); // 1万个token
        await zyToken.approve(exchange.target, initialLiquidity);
        await exchange.fundContract(initialLiquidity);
        
        console.log("初始流动性:", ethers.formatUnits(initialLiquidity, 18), "tokens");
        
        // 用户1 购买
        await exchange.connect(user).buyTokens({ value: ethers.parseEther("1") }); // 买4000个
        let remaining = await zyToken.balanceOf(exchange.target);
        console.log("用户1购买后剩余:", ethers.formatUnits(remaining, 18), "tokens");
        
        // 用户2 购买
        const [, , user2] = await ethers.getSigners();
        await exchange.connect(user2).buyTokens({ value: ethers.parseEther("1") }); // 买4000个
        remaining = await zyToken.balanceOf(exchange.target);
        console.log("用户2购买后剩余:", ethers.formatUnits(remaining, 18), "tokens");
        
        // 用户3 尝试购买，但流动性不足
        const [, , , user3] = await ethers.getSigners();
        await expect(
            exchange.connect(user3).buyTokens({ value: ethers.parseEther("1") })
        ).to.be.revertedWith("Insufficient tokens in contract");
        
        console.log("❌ 用户3购买失败：流动性不足");
    });
});
