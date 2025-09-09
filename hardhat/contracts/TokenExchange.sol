// SPDX-License-Identifier: MIT
pragma solidity ^0.8.21;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract TokenExchange is Ownable, ReentrancyGuard {
    IERC20 public zyToken;
    
    // 兑换比例：1 ETH = 4000 ZY Token
    uint256 public constant EXCHANGE_RATE = 4000;
    
    // 事件
    event TokensPurchased(address indexed buyer, uint256 ethAmount, uint256 tokenAmount);
    
    constructor(address _zyToken, address initialOwner) Ownable(initialOwner) {
        zyToken = IERC20(_zyToken);
    }
    
    /**
     * @dev 用户用 ETH 购买 ZY Token
     * 1 ETH = 4000 ZY Token
     */
    function buyTokens() external payable nonReentrant {
        require(msg.value > 0, "ETH amount must be greater than 0");
        
        uint256 tokenAmount = msg.value * EXCHANGE_RATE;
        require(zyToken.balanceOf(address(this)) >= tokenAmount, "Insufficient tokens in contract");
        
        // 转账 ZY Token 给用户
        require(zyToken.transfer(msg.sender, tokenAmount), "Token transfer failed");
        
        emit TokensPurchased(msg.sender, msg.value, tokenAmount);
    }
    
    /**
     * @dev 合约拥有者为合约添加 ZY Token 流动性
     * @param tokenAmount 要添加的 token 数量
     */
    function fundContract(uint256 tokenAmount) external onlyOwner {
        require(zyToken.transferFrom(msg.sender, address(this), tokenAmount), "Token transfer failed");
    }
    
    /**
     * @dev 卖出ZY代币换取ETH（供质押合约调用）
     * @param tokenAmount 要卖出的ZY数量
     * @return ethAmount 获得的ETH数量
     */
    function sellZY(uint256 tokenAmount) external returns (uint256 ethAmount) {
        require(tokenAmount > 0, "Token amount must be greater than 0");
        
        // 计算可以换取的ETH数量 (1 ETH = 4000 ZY，所以 ZY / 4000 = ETH)
        ethAmount = tokenAmount / EXCHANGE_RATE;
        require(address(this).balance >= ethAmount, "Insufficient ETH in contract");
        
        // 从调用者那里收取ZY代币
        require(zyToken.transferFrom(msg.sender, address(this), tokenAmount), "Token transfer failed");
        
        // 发送ETH给调用者
        payable(msg.sender).transfer(ethAmount);
        
        return ethAmount;
    }
    
    /**
     * @dev 获取合约中 ZY Token 余额
     */
    function getContractTokenBalance() external view returns (uint256) {
        return zyToken.balanceOf(address(this));
    }
    
    /**
     * @dev 获取合约中 ETH 余额
     */
    function getContractETHBalance() external view returns (uint256) {
        return address(this).balance;
    }
}