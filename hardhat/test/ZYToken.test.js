const { expect } = require("chai");

describe("ZYToken", function () {
  let zyToken;
  let owner;
  let addr1;

  beforeEach(async function () {
    [owner, addr1] = await ethers.getSigners();
    const ZYToken = await ethers.getContractFactory("ZYToken");
    zyToken = await ZYToken.deploy(owner.address);
    await zyToken.waitForDeployment();
  });

  describe("部署", function () {
    it("应该设置正确的名称和符号", async function () {
      expect(await zyToken.name()).to.equal("ZY Token");
      expect(await zyToken.symbol()).to.equal("ZY");
    });

    it("应该给部署者铸造初始供应量", async function () {
      const totalSupply = await zyToken.totalSupply();
      expect(totalSupply).to.equal(ethers.parseEther("100000"));
      
      const ownerBalance = await zyToken.balanceOf(owner.address);
      expect(ownerBalance).to.equal(totalSupply);
    });

    it("应该设置正确的所有者", async function () {
      expect(await zyToken.owner()).to.equal(owner.address);
    });
  });

  describe("铸造", function () {
    it("只有所有者能够铸造代币", async function () {
      const mintAmount = ethers.parseEther("1000");
      
      await zyToken.mint(addr1.address, mintAmount);
      expect(await zyToken.balanceOf(addr1.address)).to.equal(mintAmount);
    });

    it("非所有者不能铸造代币", async function () {
      const mintAmount = ethers.parseEther("1000");
      
      await expect(
        zyToken.connect(addr1).mint(addr1.address, mintAmount)
      ).to.be.revertedWithCustomError(zyToken, "OwnableUnauthorizedAccount");
    });
  });
});