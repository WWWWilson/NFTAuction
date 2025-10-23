// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";

contract AuctionV2 is Initializable {
    struct AuctionInfo {
        address seller; //卖家
        uint256 duration; //拍卖持续时间
        uint256 startPrice; //起始价格
        uint256 startTime;
        bool settled; //是否结束
        address highestBidder; //最高出价者
        uint256 highestBid; //最高价格
        address nftContract; //nft地址
        uint256 tokenId; //nft Id
    }

    //状态变量
    mapping(uint256 => AuctionInfo) public auctions;
    //下一个拍卖的id
    uint256 public nextAuctionId;

    //管理员地址
    address public admin;

    function initialize() public initializer {
        admin = msg.sender;
    }

    //创建拍卖
    function createAuction(
        uint256 _duraction,
        uint256 _startPrice,
        address _nftAddress,
        uint256 _tokenId
    ) public {
        //只有管理员可以创建拍卖
        require(msg.sender == admin, "Only admin can create auction");
        require(_duraction > 0, "Duraction must be greater than 0");
        require(_startPrice > 0, "Start price must be greater than 0");
        auctions[nextAuctionId] = AuctionInfo({
            seller: msg.sender,
            duration: _duraction,
            startPrice: _startPrice,
            settled: false,
            highestBidder: address(0),
            highestBid: 0,
            startTime: block.timestamp,
            nftContract: _nftAddress,
            tokenId: _tokenId
        });
    }

    //买家参与买单
    function placeBid(uint256 _auctionId) external payable {
        AuctionInfo storage auction = auctions[_auctionId];
        //判断当前拍卖是否结束
        require(
            !auction.settled &&
                auction.startTime + auction.duration > block.timestamp,
            "Auction has end"
        );
        require(
            msg.value > auction.highestBid && msg.value >= auction.startPrice,
            "Bid must be higher than the current highest bid"
        );
        //返回之前的最高出价者
        if (auction.highestBidder != address(0)) {
            payable(auction.highestBidder).transfer(auction.highestBid);
        }

        auction.highestBidder = msg.sender;
        auction.highestBid = msg.value;
    }

    function testHello() public pure returns (string memory) {
        return "hello world";
    }
}
