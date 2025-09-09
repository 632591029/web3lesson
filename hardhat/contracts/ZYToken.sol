// SPDX-License-Identifier: MIT
pragma solidity ^0.8.21;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract ZYToken is ERC20, Ownable {
    uint256 public constant INITIAL_SUPPLY = 100000 * 10**18;
    
    constructor(address initialOwner) ERC20("ZY Token", "ZY") Ownable(initialOwner) {
        _mint(initialOwner, INITIAL_SUPPLY);
    }

    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }
}