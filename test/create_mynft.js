const { expect } = require("chai");
const { ethers, deployments } = require("hardhat");

describe("Test auction", async function () {
  it("should be ok", async function () {
    await main();
  });
});

async function main() {
  await deployments.fixture(["deployNftAuction"]);
  const nftAuctionProxy = await deployments.get("AuctionProxy");

  const [signer, buyer] = await ethers.getSigner();

  //1.部署ERC721合约
  const MyNft = await ethers.getContractFactory("MyNFT");
  const myNft = await MyNft.deploy();
  await myNft.waitForDeployment();
  const myNftAddress = await myNft.getAddress();
  console.log("myNftAddress : ", myNftAddress);

  //mint 10个 nft
  for (let i = 0; i < 10; i++) {
    await myNft.mintNFT(signer.address, i + 1);
  }

  const tokenId = 1;
  //2.调用createAuction 方法创建拍卖
  const nftAuction = await ethers.getContractAt(
    "Auction",
    nftAuctionProxy.address
  );

  //给代理合约授权
  await myNft.connect(signer).setApprovalForAll(nftAuctionProxy.address, true);

  await nftAuction.createAuction(
    10 * 1000,
    ethers.parseEther("0.01"),
    ethers.ZeroAddress,
    tokenId
  );

  const auction = await nftAuction.auctions(0);
  console.log("创建拍卖成功：", auction);

  //3.购买者参与拍卖
  await nftAuction
    .connect(buyer)
    .placeBid(0, { value: ethers.parseEther("0.01") });

  //4.结束拍卖 等待10s
  await new Promise((resolve) => setTimeout(resolve, 10 * 1000));
  await nftAuction.connect(signer).endAuction(0);

  //验证结果
  const auctionResult = await nftAuction.auction(0);
  console.log("结束拍卖后读取拍卖成功", auctionResult);
  expect(auctionResult.highestBidder).to.equal(buyer.address);
  expect(auctionResult.highestBid).to.equal(ethers.parseEther("0.01"));

  //验证NFT所有权
  const owner = await myNft.owner(tokenId);
  console.log("owner:", owner);
  expect(owner).to.equal(buyer.address);
}
