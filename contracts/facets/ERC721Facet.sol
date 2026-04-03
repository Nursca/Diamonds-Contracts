// SPDX-License-Identifier: MIT
pragma solidity 0.8.27;

import "../libraries/LibAppStroage.sol";

contract ERC721Facet {

    event Transfer(address indexed from, address indexed to, uint256 indexed tokenId);
    event Approval(address indexed owner, address indexed approved, uint256 indexed tokenId);
    event ApprovalForAll(address indexed owner, address indexed operator, bool approved);

    function initERC721(string memory _name, string memory _symbol) external {
        AppStorage storage s = LibAppStorage.appStorage();

        s.name = _name;
        s.symbol = _symbol;  
    }

    function supportsInterface(bytes4 interfaceId) external pure returns (bool) {
        return 
        interfaceId == 0x80ac58cd ||
        interfaceId == 0x5b5e139f ||
        interfaceId == 0x01ffc9a7;
    }

    function name() external view returns (string memory) {
        return LibAppStorage.appStorage().name;
    }

    function symbol() external view returns (string memory) {
        return LibAppStorage.appStorage().symbol;
    }

    function tokenURI(uint256 tokenId) external view returns (string memory) {
        AppStorage storage s = LibAppStorage.appStorage();
        require(s.owners[tokenId] != address(0), "ERC721: nonexistent token");
        return s.tokenURIs[tokenId];
    }

    function balanceOf(address owner) external view returns (uint256) {
        require(owner != address(0), "ERC721: zero address");
        return LibAppStorage.appStorage().balances[owner];
    }

    function ownerOf(uint256 tokenId) external view returns (address) {
        AppStorage storage s = LibAppStorage.appStorage();
        address owner = s.owners[tokenId];
        require(owner != address(0), "ERC721: nonexistent token");
        return owner;
    }

    function approve(address to, uint256 tokenId) external {
        AppStorage storage s = LibAppStorage.appStorage();
        address owner = s.owners[tokenId];
        require( msg.sender == owner || s.operatorApprovals[owner][msg.sender], "ERC721: not owner/operator");

        s.tokenApprovals[tokenId] = to;
        emit Approval(owner, to, tokenId);
    }

    function getApproved(uint256 tokenId) external view returns (address) {
        return LibAppStorage.appStorage().tokenApprovals[tokenId];
    }

    function setApprovalForAll(address operator, bool approved) external {
        AppStorage storage s = LibAppStorage.appStorage();
        s.operatorApprovals[msg.sender][operator] = approved;

        emit ApprovalForAll(msg.sender, operator, approved);
    }

    function isApprovedForAll(address owner, address operator) external view returns (bool) {
        return LibAppStorage.appStorage().operatorApprovals[owner][operator];
    }

    function transferFrom(address from, address to, uint256 tokenId) external {
        _transfer(from, to, tokenId);
    }

    function _transfer(address from, address to, uint256 tokenId) internal {
        AppStorage storage s = LibAppStorage.appStorage();
        address owner = s.owners[tokenId];

        require(owner == from, "ERC721: wrong owner");
        require(to != address(0), "ERC721: transfer to zero");
        require(!s.isStaked[tokenId], "ERC721: token is staked");
        require(msg.sender == owner || s.tokenApprovals[tokenId] == msg.sender || s.operatorApprovals[owner][msg.sender], "ERC721: not authorised");

        delete s.tokenApprovals[tokenId];

        s.balances[from]--;
        s.balances[to]++;
        s.owners[tokenId] = to;

        emit Transfer(from, to, tokenId);
    }

    function mint(address to, uint256 tokenId, string calldata uri) external {
        AppStorage storage s = LibAppStorage.appStorage();
        require(to != address(0), "ERC721: mint to zero address");
        require(s.owners[tokenId] == address(0), "ERC721: already minted");

        s.balances[to]++;
        s.owners[tokenId] = to;
        s.tokenURIs[tokenId] = uri;
        s.totalSupply++;

        emit Transfer(address(0), to, tokenId);
    }
}