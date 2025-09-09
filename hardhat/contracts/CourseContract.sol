// SPDX-License-Identifier: MIT
pragma solidity ^0.8.21;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract CourseContract is Ownable, ReentrancyGuard {
    IERC20 public zyToken;
    
    // 链上只存储关键信息
    struct Course {
        uint256 price;       // 课程价格（ZY代币数量）
        address author;      // 课程作者
        bool exists;         // 课程是否存在
    }
    
    // 存储课程的链上信息
    mapping(uint256 => Course) public courses;
    // 记录用户购买状态：课程ID => 用户地址 => 是否已购买
    mapping(uint256 => mapping(address => bool)) public hasPurchased;
    
    // 事件
    event CourseCreated(uint256 indexed courseId, uint256 price, address indexed author);
    event CoursePurchased(uint256 indexed courseId, address indexed buyer, uint256 price);
    
    constructor(address _zyToken, address initialOwner) Ownable(initialOwner) {
        zyToken = IERC20(_zyToken);
    }
    
    // 创建课程（链上只记录价格和作者）
    function createCourse(uint256 courseId, uint256 price) external {
        require(price > 0, "Price must be greater than 0");
        require(!courses[courseId].exists, "Course already exists");
        
        courses[courseId] = Course({
            price: price,
            author: msg.sender,
            exists: true
        });
        
        emit CourseCreated(courseId, price, msg.sender);
    }
    
    // 购买课程
    function purchaseCourse(uint256 courseId) external nonReentrant {
        Course memory course = courses[courseId];
        require(course.exists, "Course does not exist");
        require(!hasPurchased[courseId][msg.sender], "Already purchased");
        require(msg.sender != course.author, "Cannot buy your own course");
        
        // 检查用户ZY代币余额
        require(zyToken.balanceOf(msg.sender) >= course.price, "Insufficient balance");
        
        // 将ZY代币从用户转给作者
        require(zyToken.transferFrom(msg.sender, course.author, course.price), "Transfer failed");
        
        // 记录购买状态
        hasPurchased[courseId][msg.sender] = true;
        
        emit CoursePurchased(courseId, msg.sender, course.price);
    }
    
    // 检查用户是否已购买课程
    function checkPurchaseStatus(uint256 courseId, address buyer) external view returns (bool) {
        return hasPurchased[courseId][buyer];
    }
    
    // 获取课程链上信息
    function getCourseInfo(uint256 courseId) external view returns (uint256 price, address author, bool exists) {
        Course memory course = courses[courseId];
        return (course.price, course.author, course.exists);
    }
}