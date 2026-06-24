pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/BilletChain.sol";
import "./MockV3Aggregator.sol";

contract BilletChainTest is Test {
    BilletChain public billetChain;
    MockV3Aggregator public mockOracle;
    address public organizer = address(1);
    address public buyer1 = address(2);

    function setUp() public {
        vm.startPrank(organizer);
        mockOracle = new MockV3Aggregator(2000 * 10**8); // 1 Crypto = 2000€
        billetChain = new BilletChain(address(mockOracle), 50 * 10**18, 5); // Billet à 50€
        vm.stopPrank();
    }

    function testAchatInitial() public {
        uint256 price = billetChain.getTicketPriceInCrypto();
        hoax(buyer1, 10 ether);
        billetChain.buyInitialTicket{value: price}();
        assertEq(billetChain.ownerOf(0), buyer1);
    }

    function testPlafondRevente() public {
        uint256 price = billetChain.getTicketPriceInCrypto();
        hoax(buyer1, 10 ether);
        billetChain.buyInitialTicket{value: price}();

        uint256 tropCher = (price * 115) / 100; // 115%
        vm.prank(buyer1);
        vm.expectRevert("Plafond dépassé");
        billetChain.listForResale(0, tropCher);
    }
}