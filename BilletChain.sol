pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

interface AggregatorV3Interface {
    function latestRoundData() external view returns (
        uint80 roundId, int256 answer, uint256 startedAt, uint256 updatedAt, uint80 answeredInRound
    );
}

contract BilletChain is ERC721, Ownable {
    AggregatorV3Interface internal immutable priceFeed;
    
    uint256 public immutable MAX_TICKETS;
    uint256 public nextTicketId;
    uint256 public ticketPriceEuro; 

    struct TicketInfo {
        uint256 initPriceCrypto;
        uint256 reventePrice;
        bool isInRevente;
    }

    mapping(uint256 => TicketInfo) public tickets;

    event TicketPurchased(address indexed buyer, uint256 indexed tokenId, uint256 cryptoAmount);
    event TicketOfferedForResale(uint256 indexed tokenId, uint256 price);
    event ResalePurchased(address indexed buyer, uint256 indexed tokenId, uint256 cryptoAmount);

    constructor(
        address _priceFeedAddress, 
        uint256 _priceEuro, 
        uint256 _maxTickets
    ) ERC721("BilletChain", "TKT") Ownable(msg.sender) {
        priceFeed = AggregatorV3Interface(_priceFeedAddress);
        ticketPriceEuro = _priceEuro;
        MAX_TICKETS = _maxTickets;
    }

    # Euro to Crypto
    function getTicketPriceInCrypto() public view returns (uint256) {
        (, int256 answer, , , ) = priceFeed.latestRoundData();
        require(answer > 0, "Donnee Oracle invalide");
        uint256 cryptoPriceToEuro = uint256(answer); 
        
        return (ticketPriceEuro * 10**8) / cryptoPriceToEuro;
    }

    # 2.1 Vente initiale
    function buyInitialTicket() external payable {
        require(nextTicketId < MAX_TICKETS, "Complet");
        uint256 cryptoRequired = getTicketPriceInCrypto();
        require(msg.value == cryptoRequired, "Mauvais montant de Crypto");

        uint256 tokenId = nextTicketId;
        nextTicketId++;

        tickets[tokenId] = TicketInfo({
            initPriceCrypto: msg.value,
            reventePrice: 0,
            isInRevente: false
        });

        _safeMint(msg.sender, tokenId);
        payable(owner()).transfer(msg.value); 

        emit TicketPurchased(msg.sender, tokenId, msg.value);
    }

    # 2.2 Revente
    function listForResale(uint256 tokenId, uint256 price) external {
        require(ownerOf(tokenId) == msg.sender, "Accès refusé");
        
        uint256 maxPrice = (tickets[tokenId].initPriceCrypto * 110) / 100;
        require(price <= maxPrice, "Plafond dépassé");

        tickets[tokenId].reventePrice = price;
        tickets[tokenId].isInRevente = true;

        emit TicketOfferedForResale(tokenId, price);
    }

    function buyResaleTicket(uint256 tokenId) external payable {
        TicketInfo storage ticket = tickets[tokenId];
        require(ticket.isInRevente, "Billet pas en vente");
        require(msg.value == ticket.reventePrice, "Mauvais montant");

        address seller = ownerOf(tokenId);
        ticket.isInRevente = false;
        ticket.reventePrice = 0;

        payable(seller).transfer(msg.value);
        _transfer(seller, msg.sender, tokenId);

        emit ResalePurchased(msg.sender, tokenId, msg.value);
    }

    # 2.4 Consultation
    function getTicketsForSaleCount(uint256[] memory tokenIds) external view returns (uint256) {
        uint256 count = 0;
        for (uint256 i = 0; i < tokenIds.length; i++) {
            if (tickets[tokenIds[i]].isInRevente) {
                count++;
            }
        }
        return count;
    }
}