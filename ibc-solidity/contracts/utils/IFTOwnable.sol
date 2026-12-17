// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.28;

import { IPausable } from "../interfaces/IPausable.sol";
import { IFTBaseUpgradeable } from "./IFTBaseUpgradeable.sol";
import { OwnableUpgradeable } from "@openzeppelin-upgradeable/access/OwnableUpgradeable.sol";
import {
    ERC20BurnableUpgradeable
} from "@openzeppelin-upgradeable/token/ERC20/extensions/ERC20BurnableUpgradeable.sol";
import { UUPSUpgradeable } from "@openzeppelin-contracts/proxy/utils/UUPSUpgradeable.sol";
import { PausableUpgradeable } from "@openzeppelin-upgradeable/utils/PausableUpgradeable.sol";

/// @title IFT Ownable
/// @notice This is the ownable and upgradable implementation of IFT
/// @dev The owner can pause and unpause every bridge flow: transfers, mints and refunds. Admin functions and local
/// token transfers stay available while paused.
/// @dev Local minting is controlled by the mint owner, which is initialized to the owner and can be transferred
/// once by the owner.
/// @dev If you need a custom IFT implementation, then inherit from IFTBaseUpgradeable instead of deploying this
/// contract directly
contract IFTOwnable is
    IPausable,
    IFTBaseUpgradeable,
    ERC20BurnableUpgradeable,
    OwnableUpgradeable,
    UUPSUpgradeable,
    PausableUpgradeable
{
    /// @notice The address authorized to mint tokens
    address public mintOwner;

    /// @notice Whether the mint owner has already been changed from its initial value
    bool public mintOwnerLocked;

    /// @notice Emitted when the mint owner is set
    /// @param previousMintOwner The previous mint owner
    /// @param newMintOwner The new mint owner
    event MintOwnerSet(address indexed previousMintOwner, address indexed newMintOwner);

    /// @notice The caller is not the mint owner
    /// @param caller The caller address
    error IFTUnauthorizedMintOwner(address caller);

    /// @notice The mint owner has already been changed once
    error IFTMintOwnerAlreadySet();

    /// @notice The new mint owner is invalid
    error IFTInvalidMintOwner();

    // natlint-disable-next-line MissingNotice
    constructor() {
        _disableInitializers();
    }

    /// @notice Initializes the IFTOwnable contract
    /// @dev The mint owner is initialized to the owner.
    /// @param owner_ The owner of the contract
    /// @param erc20Name The name of the ERC20 token
    /// @param erc20Symbol The symbol of the ERC20 token
    /// @param ics27Gmp The address of the ICS27-GMP contract
    // natlint-disable-next-line MissingInheritdoc
    function initialize(
        address owner_,
        string calldata erc20Name,
        string calldata erc20Symbol,
        address ics27Gmp
    )
        external
        initializer
    {
        __Ownable_init(owner_);
        __Pausable_init();
        __IFTBase_init(erc20Name, erc20Symbol, ics27Gmp);

        mintOwner = owner_;
        emit MintOwnerSet(address(0), owner_);
    }

    /// @notice Restricts access to the mint owner
    modifier onlyMintOwner() {
        require(_msgSender() == mintOwner, IFTUnauthorizedMintOwner(_msgSender()));
        _;
    }

    /// @notice Mints tokens to an account
    /// @dev Only callable by the mint owner
    /// @param mintAddress Address to mint tokens to
    /// @param amount Amount of tokens to mint
    // natlint-disable-next-line MissingInheritdoc
    function mint(address mintAddress, uint256 amount) external onlyMintOwner {
        _mint(mintAddress, amount);
    }

    /// @notice Transfers the mint permission to a new address
    /// @dev Only callable by the owner and only once. Once set, the mint owner is locked forever.
    /// @param newMintOwner The new mint owner
    function setMintOwner(address newMintOwner) external onlyOwner {
        require(!mintOwnerLocked, IFTMintOwnerAlreadySet());
        require(newMintOwner != address(0) && newMintOwner != mintOwner, IFTInvalidMintOwner());
        emit MintOwnerSet(mintOwner, newMintOwner);
        mintOwner = newMintOwner;
        mintOwnerLocked = true;
    }

    /// @inheritdoc IPausable
    function pause() external onlyOwner {
        _pause();
    }

    /// @inheritdoc IPausable
    function unpause() external onlyOwner {
        _unpause();
    }

    /// @inheritdoc IFTBaseUpgradeable
    /// @dev Outbound transfers revert while paused
    function _beforeIFTTransfer(
        address,
        string calldata,
        string calldata,
        uint256,
        uint64
    )
        internal
        virtual
        override(IFTBaseUpgradeable)
        whenNotPaused
    { }
    // solhint-disable-previous-line no-empty-blocks

    /// @inheritdoc IFTBaseUpgradeable
    /// @dev Inbound mints revert while paused, so ICS27-GMP writes an error acknowledgement
    function _beforeIFTMint(
        string memory,
        address,
        uint256
    )
        internal
        virtual
        override(IFTBaseUpgradeable)
        whenNotPaused
    { }
    // solhint-disable-previous-line no-empty-blocks

    /// @inheritdoc IFTBaseUpgradeable
    /// @dev Refunds revert while paused, so the acknowledgement or timeout can be relayed again after unpausing
    function _beforeIFTRefund(
        string memory,
        uint64,
        address,
        uint256
    )
        internal
        virtual
        override(IFTBaseUpgradeable)
        whenNotPaused
    { }
    // solhint-disable-previous-line no-empty-blocks

    /// @inheritdoc IFTBaseUpgradeable
    function _onlyAuthority() internal view override(IFTBaseUpgradeable) onlyOwner { }
    // solhint-disable-previous-line no-empty-blocks

    /// @inheritdoc UUPSUpgradeable
    function _authorizeUpgrade(address) internal view override(UUPSUpgradeable) onlyOwner { }
    // solhint-disable-previous-line no-empty-blocks
}
