// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import "../libraries/LibAppStroage.sol";

// This token is the CURRENCY for the Marketplace.  MarketplaceFacet
// will call LibERC20.transferFrom() internally rather than going
// through the external function that is why we expose an internal
// library (LibERC20) alongside the public facet.

library LibERC20 {
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    function transferFrom(
        AppStorage storage s,
        address from,
        address to,
        uint256 amount
    ) internal {
        require(to != address(0), "invalid address");
        require(s.erc20Balances[from] >= amount, "insufficient balance");

        if (from != msg.sender) {
            uint256 allowed = s.erc20Allowances[from][msg.sender];
            require(allowed >= amount, "insufficient allowance");
            unchecked {
                s.erc20Allowances[from][msg.sender] = allowed - amount;
            }

            emit Approval(from, msg.sender, s.erc20Allowances[from][msg.sender]);
        }

        unchecked {
            s.erc20Balances[from] -= amount;
            s.erc20Balances[to] += amount;
        }
        emit Transfer(from, to, amount);
    }

    function mint(
        AppStorage storage s,
        address to,
        uint256 amount
    ) internal {
        require(to != address(0), "invalid address");
        s.erc20TotalSupply += amount;
        s.erc20Balances[to] += amount;
        emit Transfer(address(0), to, amount);
    }
}

contract ERC20Facet {
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    function initERC20( string calldata _name, string calldata _symbol, uint8 _decimals) external {
        AppStorage storage s = LibAppStorage.appStorage();
        require(bytes(s.erc20Name).length == 0, "already initialised");
        s.erc20Name     = _name;
        s.erc20Symbol   = _symbol;
        s.erc20Decimals = _decimals;
    }

    function erc20Name() external view returns (string memory) {
        return LibAppStorage.appStorage().erc20Name;   
    }

    function erc20Symbol() external view returns (string memory) {
        return LibAppStorage.appStorage().erc20Symbol;
    }

    function decimals() external view returns (uint8) {
        return LibAppStorage.appStorage().erc20Decimals;
    }

    function erc20TotalSupply() external view returns (uint256) {
        return LibAppStorage.appStorage().erc20TotalSupply;
    }

    function erc20BalanceOf(address account) external view returns (uint256) {
        return LibAppStorage.appStorage().erc20Balances[account];
    }

    function allowance(address owner, address spender) external view returns (uint256) {
        return LibAppStorage.appStorage().erc20Allowances[owner][spender];
    }

    function erc20Approve(address spender, uint256 amount) external returns (bool) {
        AppStorage storage s = LibAppStorage.appStorage();
        require(spender != address(0), "invalid address");
        s.erc20Allowances[msg.sender][spender] = amount;

        emit Approval(msg.sender, spender, amount);
        return true;
    }

    function erc20Transfer(address to, uint256 amount) external returns (bool) {
        AppStorage storage s = LibAppStorage.appStorage();
        LibERC20.transferFrom(s, msg.sender, to, amount);
        return true;
    }

    function erc20TransferFrom(address from, address to, uint256 amount) external returns (bool) {
        AppStorage storage s = LibAppStorage.appStorage();
        LibERC20.transferFrom(s, from, to, amount);
        return true;
    }

    function mint(address to, uint256 amount) external {
        AppStorage storage s = LibAppStorage.appStorage();
        if (s.multisigOwners.length > 0) {
            require(s.isMultisigOwner[msg.sender], "not a multisig owner");
        }
        LibERC20.mint(s, to, amount);
    }

    function supportsERC20Interface(bytes4 interfaceId) external pure returns (bool) {
        return interfaceId == 0x36372b07;
    }

}