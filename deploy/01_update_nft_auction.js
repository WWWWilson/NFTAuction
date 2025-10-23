const { deployments, upgrades } = require("hardhat");

const fs = require("fs");
const path = require("path");

module.exports = async ({ getNamedAccounts, deployments }) => {
  const { save } = deployments;
  const { deployer } = await getNamedAccounts();
  console.log("部署用户地址：", deployer);

  //读取./deploy/proxyNftAuction.json
  const storePath = path.resolve(__dirname, "./proxyNftAuction.json");
  const storeData = fs.readFileSync(storePath, "utf-8");
  const { proxyAddress, implAddress, abi } = JSON.parse(storeData);

  //升级版的业务合约
  const NftAuctionV2 = await ethers.getContractFactory("AuctionV2");

  //升级代理合约
  const nftAuctionProxyV2 = await upgrades.upgradeProxy(
    proxyAddress,
    NftAuctionV2
  );
  await nftAuctionProxyV2.waitForDeployment();

  const proxyAddressV2 = await nftAuctionProxyV2.getAddress();

  // fs.writeFileSync(
  //   storePath,
  //   JSON.stringify({
  //     proxyAddress,
  //     implAddress,
  //     abi: NftAuction.interface.format("json"),
  //   })
  // );

  // await save("AuctionProxy", {
  //   abi: NftAuction.interface.format("json"),
  //   address: proxyAddress,
  //   args: [],
  //   log: true,
  // });
};

module.exports.tags = ["updateNftAuction"];
