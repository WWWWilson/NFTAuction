// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";

contract Auction is Initializable {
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
        address tokenAddress; //支付类型 0:ETH 1:ERC20
    }

    //状态变量
    mapping(uint256 => AuctionInfo) public auctions;

    //下一个拍卖的id
    uint256 public nextAuctionId;

    //管理员地址
    address public admin;

    mapping(address => AggregatorV3Interface) public priceFeeds;

    function initialize() public initializer {
        admin = msg.sender;
    }

    function setPriceETHFeed(
        address tokenAddress,
        address _priceETHFeed
    ) public {
        priceFeeds[tokenAddress] = AggregatorV3Interface(_priceETHFeed);
    }

    function getChainlinkDataFeedLatesAnswer(
        address tokenAddress
    ) public view returns (int) {
        AggregatorV3Interface priceFeed = priceFeeds[tokenAddress];
        (, int256 answer, , , ) = priceFeed.latestRoundData();
        return answer;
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
            tokenId: _tokenId,
            tokenAddress: address(0)
        });
    }

    //买家参与买单
    function placeBid(
        uint256 _auctionId,
        uint256 _amount,
        address _tokenAddress
    ) external payable {
        AuctionInfo storage auction = auctions[_auctionId];
        //判断当前拍卖是否结束
        require(
            !auction.settled &&
                auction.startTime + auction.duration > block.timestamp,
            "Auction has end"
        );

        uint payValue;
        if (_tokenAddress != address(0)) {
            payValue =
                _amount *
                uint(getChainlinkDataFeedLatesAnswer(_tokenAddress));
        } else {
            _amount = msg.value;
            payValue =
                _amount *
                uint(getChainlinkDataFeedLatesAnswer(address(0)));
        }

        //返回之前的最高出价者
        // if (auction.highestBidder != address(0)) {
        //     payable(auction.highestBidder).transfer(auction.highestBid);
        // }

        //检查是否是 ERC20资产
        uint startPriceValue = auction.startPrice *
            uint(getChainlinkDataFeedLatesAnswer(auction.tokenAddress));
        uint highestBidValue = auction.highestBid *
            uint(getChainlinkDataFeedLatesAnswer(auction.tokenAddress));

        require(
            payValue >= startPriceValue && payValue > highestBidValue,
            "Bid must be higher than the current highest bid"
        );

        //转移代币到合约
        IERC20(_tokenAddress).transferFrom(msg.sender, address(this), _amount);
        if (auction.tokenAddress == address(0)) {
            payable(auction.highestBidder).transfer(auction.highestBid);
        } else {
            //退回之前的ERC20
            IERC20(auction.tokenAddress).transfer(
                auction.highestBidder,
                auction.highestBid
            );
        }
        auction.tokenAddress = _tokenAddress;
        auction.highestBidder = msg.sender;
        auction.highestBid = _amount;
    }

    //结束拍卖
    function endAuction(uint256 _auctionID) external {
        AuctionInfo storage auction = auctions[_auctionID];
        //判断当前拍卖是否结束
        require(
            !auction.settled &&
                auction.startTime + auction.duration < block.timestamp,
            "Auction has not ended"
        );
        //转移NFT到最高出价者
        IERC721(auction.nftContract).safeTransferFrom(
            admin,
            auction.highestBidder,
            auction.tokenId
        );
        //转移剩余的资金到卖家
        payable(address(this)).transfer(address(this).balance);
        auction.settled = true;
    }
}
