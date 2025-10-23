const { expect } = require("chai");
const { ethers, deployments, upgrades } = require("hardhat");

describe("Test upgrade", async function () {
  it("should be able to deploy", async function () {
    //1.部署业务合约
    await deployments.fixture(["deployNftAuction"]);

    const nftAuctionProxy = await deployments.get("AuctionProxy");

    //2.调用createAuction 方法创建拍卖
    const nftAuction = await ethers.getContractAt(
      "Auction",
      nftAuctionProxy.address
    );

    await nftAuction.createAuction(
      100 * 1000,
      ethers.parseEther("0.01"),
      ethers.ZeroAddress,
      1
    );

    const auction = await nftAuction.auctions(0);
    console.log("创建拍卖成功：", auction);

    const implAddress1 = await upgrades.erc1967.getImplementationAddress(
      nftAuctionProxy.address
    );

    //3.升级合约
    await deployments.fixture("updateNftAuction");

    const implAddress2 = await upgrades.erc1967.getImplementationAddress(
      nftAuctionProxy.address
    );

    //4.读取合约的 auction[0]

    const auction2 = await nftAuction.auctions(0);
    console.log("升级后读取拍卖成功:", auction2);

    expect(auction2.starTime).to.equal(auction.starTime);
    expect(implAddress1).to.not.equal(implAddress2);
  });
});
