// SPDX-License-Identifier: MIT
pragma solidity ^0.8.21;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * 完整DeFi质押流程：
 * 
 * 质押流程：
 * ZY → [TokenExchange] → ETH → [WETH.deposit] → WETH → [Uniswap] → USDT → [AAVE] → aUSDT
 * 
 * 解押流程：
 * aUSDT → [AAVE] → USDT → [Uniswap] → WETH → [WETH.withdraw] → ETH → [TokenExchange] → ZY
 * 
 * 收益分配：
 * 总收益 = AAVE利息收益
 * 用户收益 = 总收益 * 80% (转换为ZY发放)
 * 平台收益 = 总收益 * 20% (管理费)
 */
interface ITokenExchange {
    function sellZY(uint256 zyAmount) external returns (uint256 ethReceived);
}

// Uniswap V3 Router接口
interface ISwapRouter {
    struct ExactInputSingleParams {
        address tokenIn;
        address tokenOut;
        uint24 fee;
        address recipient;
        uint256 deadline;
        uint256 amountIn;
        uint256 amountOutMinimum;
        uint160 sqrtPriceLimitX96;
    }
    
    function exactInputSingle(ExactInputSingleParams calldata params)
        external
        payable
        returns (uint256 amountOut);
}

// AAVE V3 Pool接口
interface IPool {
    function supply(address asset, uint256 amount, address onBehalfOf, uint16 referralCode) external;
    function withdraw(address asset, uint256 amount, address to) external returns (uint256);
}

// WETH接口
interface IWETH {
    function deposit() external payable;
    function withdraw(uint256 amount) external;
}

/**
 * @title ZYStakingFinal
 * @dev 简化的质押合约：ZY → ETH → USDT → AAVE
 */
contract ZYStakingFinal is Ownable, ReentrancyGuard {
    IERC20 public immutable zyToken;
    
    // 质押信息
    struct StakeInfo {
        uint256 zyAmount;        // 质押的ZY数量
        uint256 usdtAmount;      // 转换的USDT数量
        uint256 timestamp;       // 质押时间
        bool active;            // 是否活跃
    }
    
    // 合约地址配置
    address public tokenExchange;    // 你的兑换合约
    address public uniswapRouter;    // Uniswap路由
    address public aavePool;         // AAVE池
    address public usdt;             // USDT代币
    address public aUsdt;            // aUSDT代币
    address public weth;             // WETH代币
    
    // 用户质押数据
    mapping(address => StakeInfo) public stakes;
    
    // 常量
    uint256 public constant MIN_STAKE_AMOUNT = 10 * 10**18; // 最小质押10 ZY
    uint256 public constant MIN_STAKE_DURATION = 1 days;    // 最小质押1天
    uint256 public constant MANAGEMENT_FEE = 20;            // 管理费20%
    
    // 事件
    event Staked(address indexed user, uint256 zyAmount, uint256 usdtAmount);
    event Unstaked(address indexed user, uint256 zyAmount, uint256 userProfit, uint256 platformFee);
    
    constructor(
        address _zyToken,
        address _tokenExchange,
        address initialOwner
    ) Ownable(initialOwner) {
        zyToken = IERC20(_zyToken);
        tokenExchange = _tokenExchange;
        _initializeAddresses();
    }
    
    /**
     * @dev 初始化合约地址（根据网络）
     */
    function _initializeAddresses() internal {
        uint256 chainId = block.chainid;
        
        if (chainId == 11155111) {
            // Sepolia测试网
            uniswapRouter = 0x3bFA4769FB09eefC5a80d6E87c3B9C650f7Ae48E;
            aavePool = 0x6Ae43d3271ff6888e7Fc43Fd7321a503ff738951;
            usdt = 0xaA8E23Fb1079EA71e0a56F48a2aA51851D8433D0;
            aUsdt = 0x5b071b590a59395fE4025A0Ccc1FcC931AAc1830;
            weth = 0xfFf9976782d46CC05630D1f6eBAb18b2324d6B14;
        }
        // 本地网络地址为零，使用模拟模式
    }
    
    /**
     * @dev 质押ZY代币
     */
    function stake(uint256 zyAmount) external nonReentrant {
        require(zyAmount >= MIN_STAKE_AMOUNT, "Amount too small");
        require(!stakes[msg.sender].active, "Already staking");
        
        // 转入ZY代币
        zyToken.transferFrom(msg.sender, address(this), zyAmount);
        
        uint256 usdtAmount = 0;
        
        // 完整DeFi质押流程
        if (aavePool != address(0)) {
            // 步骤1: ZY → ETH (通过TokenExchange)
            uint256 ethAmount = _convertZYToETH(zyAmount);
            
            // 步骤2: ETH → WETH → USDT (通过Uniswap)
            usdtAmount = _convertETHToUSDT(ethAmount);
            
            // 步骤3: USDT → AAVE (存入获得aUSDT)
            _depositToAAVE(usdtAmount);
        } else {
            // 本地网络：完全模拟
            usdtAmount = zyAmount / 4; // 1 ZY = 0.25 USDT
        }
        
        // 记录质押信息
        stakes[msg.sender] = StakeInfo({
            zyAmount: zyAmount,
            usdtAmount: usdtAmount,
            timestamp: block.timestamp,
            active: true
        });
        
        emit Staked(msg.sender, zyAmount, usdtAmount);
    }
    
    /**
     * @dev 步骤1: ZY → ETH (通过你的兑换合约)
     */
    function _convertZYToETH(uint256 zyAmount) internal returns (uint256) {
        // 批准你的兑换合约使用ZY
        zyToken.approve(tokenExchange, zyAmount);
        
        // 调用你的兑换合约卖出ZY获得ETH
        uint256 ethReceived = ITokenExchange(tokenExchange).sellZY(zyAmount);
        
        require(ethReceived > 0, "ZY to ETH conversion failed");
        return ethReceived;
    }
    /**
     * @dev 步骤2: ETH → USDT (通过Uniswap)
     */
    function _convertETHToUSDT(uint256 ethAmount) internal returns (uint256) {
        // 首先将ETH转换为WETH
        IWETH(weth).deposit{value: ethAmount}();
        
        // 批准Uniswap使用WETH
        IERC20(weth).approve(uniswapRouter, ethAmount);
        
        // 设置Uniswap参数
        ISwapRouter.ExactInputSingleParams memory params = ISwapRouter.ExactInputSingleParams({
            tokenIn: weth,
            tokenOut: usdt,
            fee: 3000, // 0.3%手续费
            recipient: address(this),
            deadline: block.timestamp + 300, // 5分钟有效期
            amountIn: ethAmount,
            amountOutMinimum: 0, // 简化：不设最小输出
            sqrtPriceLimitX96: 0
        });
        
        // 执行WETH到USDT的交换
        uint256 usdtReceived = ISwapRouter(uniswapRouter).exactInputSingle(params);
        
        require(usdtReceived > 0, "WETH to USDT swap failed");
        return usdtReceived;
    }
    
    /**
     * @dev 步骤3: USDT → AAVE
     */
    function _depositToAAVE(uint256 usdtAmount) internal {
        // 批准AAVE使用USDT
        IERC20(usdt).approve(aavePool, usdtAmount);
        
        // 存入AAVE
        IPool(aavePool).supply(usdt, usdtAmount, address(this), 0);
    }
    
    /**
     * @dev 解除质押
     */
    function unstake() external nonReentrant {
        StakeInfo storage userStake = stakes[msg.sender];
        require(userStake.active, "No active stake");
        require(block.timestamp >= userStake.timestamp + MIN_STAKE_DURATION, "Min duration not met");
        
        uint256 totalProfit = 0;
        
        if (aavePool != address(0)) {
            // 真实网络：从AAVE提取用户对应的USDT
            totalProfit = _withdrawFromAAVE(userStake.usdtAmount);
        } else {
            // 本地网络：模拟收益（年化5%）
            uint256 duration = block.timestamp - userStake.timestamp;
            totalProfit = (userStake.usdtAmount * 5 * duration) / (100 * 365 days);
        }
        
        // 计算管理费和用户收益
        uint256 platformFee = (totalProfit * MANAGEMENT_FEE) / 100;
        uint256 userProfit = totalProfit - platformFee;
        
        // 返还原始ZY代币
        zyToken.transfer(msg.sender, userStake.zyAmount);
        
        // 发放用户收益（转换为ZY代币）
        if (userProfit > 0) {
            uint256 zyReward = _convertUSDTToZY(userProfit);
            if (zyToken.balanceOf(address(this)) >= zyReward) {
                zyToken.transfer(msg.sender, zyReward);
            }
        }
        
        // 平台收益留在合约中（可由owner提取）
        
        emit Unstaked(msg.sender, userStake.zyAmount, userProfit, platformFee);
        
        // 清除质押记录
        delete stakes[msg.sender];
    }
    
    /**
     * @dev 从AAVE提取用户对应的USDT
     */
    function _withdrawFromAAVE(uint256 originalUsdtAmount) internal returns (uint256) {
        // 直接用用户的USDT数量从AAVE提取
        // AAVE会自动计算收益（提取的USDT数量 > 原始投入）
        uint256 withdrawnUsdt = IPool(aavePool).withdraw(usdt, originalUsdtAmount, address(this));
        
        // 收益 = 提取金额 - 原始投入
        return withdrawnUsdt > originalUsdtAmount ? withdrawnUsdt - originalUsdtAmount : 0;
    }
    
    /**
     * @dev 将USDT收益转换为ZY代币
     */
    function _convertUSDTToZY(uint256 usdtAmount) internal pure returns (uint256) {
        // 简化版本：1 USDT = 4 ZY (根据你的汇率设置)
        // 实际项目中这里应该调用Uniswap或你的TokenExchange获取实时汇率
        return usdtAmount * 4 * 10**18 / 10**6; // USDT是6位小数，ZY是18位
    }
    
    /**
     * @dev 获取用户质押信息
     */
    function getUserStakeInfo(address user) external view returns (
        uint256 zyAmount,
        uint256 usdtAmount,
        uint256 stakingDuration,
        bool active
    ) {
        StakeInfo memory userStake = stakes[user];
        return (
            userStake.zyAmount,
            userStake.usdtAmount,
            userStake.active ? block.timestamp - userStake.timestamp : 0,
            userStake.active
        );
    }
    
    // 管理员功能：更新合约地址
    function updateTokenExchange(address _tokenExchange) external onlyOwner {
        tokenExchange = _tokenExchange;
    }
    
    /**
     * @dev 提取平台收益
     */
    function withdrawPlatformFees() external onlyOwner {
        // 提取USDT收益
        uint256 usdtBalance = IERC20(usdt).balanceOf(address(this));
        if (usdtBalance > 0) {
            IERC20(usdt).transfer(owner(), usdtBalance);
        }
        
        // 提取多余的ZY代币（如果有的话）
        uint256 zyBalance = zyToken.balanceOf(address(this));
        if (zyBalance > 0) {
            zyToken.transfer(owner(), zyBalance);
        }
    }
    
    // 接收ETH
    receive() external payable {}
}