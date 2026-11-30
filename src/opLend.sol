// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {
    SendParam, MessagingFee, MessagingReceipt, OFTReceipt
} from "@layerzerolabs/oft-evm/contracts/interfaces/IOFT.sol";
import {ERC20Upgradeable} from "@openzeppelin/contracts-upgradeable/token/ERC20/ERC20Upgradeable.sol";
import {OFTCoreUpgradeable} from "@layerzerolabs/oft-evm-upgradeable/contracts/oft/OFTCoreUpgradeable.sol";
import {OwnableUpgradeable} from "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";

/// @custom:oz-upgrades-from src/legacy/opLend/LendOperationV3.sol:LendOperationV3
contract LendOperation is OwnableUpgradeable, ERC20Upgradeable, OFTCoreUpgradeable {
    uint8 private constant DECIMALS = 6;

    /// @custom:storage-location erc7201:lend.storage.LendOperation
    struct LendOperationStorage {
        uint256 maxSupply;
        address backendSigner;
        mapping(string => bool) usedNonces;
        mapping(address => bool) whitelisted;
    }

    // keccak256(abi.encode(uint256(keccak256("lend.storage.LendOperation")) - 1)) & ~bytes32(uint256(0xff))
    bytes32 private constant LEND_OPERATION_STORAGE_LOCATION =
        0xc34f5a0174f65612ecad8374f23d6226eaf8247e0215f8f0a2fd11007837a100;

    error InvalidSignature();
    error InvalidSignatureLength();
    error NonceAlreadyUsed();

    event NonceVoided(string nonce);

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor(address lzEndpoint) OFTCoreUpgradeable(DECIMALS, lzEndpoint) {
        _disableInitializers();
    }

    function initialize(
        address initialOwner,
        string memory name,
        string memory symbol,
        uint256 maxSupply,
        address lzDelegate,
        address signer
    ) external initializer {
        __Ownable_init(initialOwner);
        __ERC20_init(name, symbol);
        __OFTCore_init(lzDelegate);

        LendOperationStorage storage $ = _getLendOperationStorage();
        $.maxSupply = maxSupply;
        $.backendSigner = signer;
    }

    function _getLendOperationStorage() private pure returns (LendOperationStorage storage $) {
        assembly {
            $.slot := LEND_OPERATION_STORAGE_LOCATION
        }
    }

    function MAX_SUPPLY() external view returns (uint256) {
        return _getLendOperationStorage().maxSupply;
    }

    function whitelisted(address user) public view returns (bool) {
        return _getLendOperationStorage().whitelisted[user];
    }

    function mint(address to, uint256 amount) public onlyOwner {
        LendOperationStorage storage $ = _getLendOperationStorage();
        require(totalSupply() + amount <= $.maxSupply, "Total supply cap exceeded");
        $.whitelisted[to] = true;
        _mint(to, amount);
    }

    function decimals() public pure virtual override returns (uint8) {
        return DECIMALS;
    }

    function adminBurn(address user, uint256 value) public onlyOwner {
        _burn(user, value);
    }

    function updateBackendSigner(address newSigner) public onlyOwner {
        _getLendOperationStorage().backendSigner = newSigner;
    }

    function whitelistUser(address user, string calldata nonce, bytes memory signature) public {
        bool isSignatureValid = verifySignature(user, nonce, signature);
        if (!isSignatureValid) revert InvalidSignature();
        _getLendOperationStorage().whitelisted[user] = true;
    }

    function whitelistUserAdmin(address user, bool state) public onlyOwner {
        _getLendOperationStorage().whitelisted[user] = state;
    }

    /// @notice Burns an unspent `nonce` so the whitelist signature carrying it can never be used.
    /// @dev With a `signature`, callable by anyone: it must be the backend signer's over
    ///      `"VOID_NONCE" ‖ token ‖ chainid ‖ nonce` (the original signature cannot be checked here: it binds the user,
    ///      which this call does not take). With an empty `signature`, the caller must be the owner (the factory:
    ///      `opLendVoidNonce`).
    function voidNonce(string calldata nonce, bytes calldata signature) external {
        LendOperationStorage storage $ = _getLendOperationStorage();

        if (signature.length == 0) {
            _checkOwner();
        } else {
            bytes32 messageHash = keccak256(abi.encodePacked("VOID_NONCE", address(this), block.chainid, nonce));
            address recovered = recoverSigner(computeEthSignedHash(messageHash), signature);
            if (recovered == address(0) || recovered != $.backendSigner) revert InvalidSignature();
        }

        if ($.usedNonces[nonce]) revert NonceAlreadyUsed();
        $.usedNonces[nonce] = true;

        emit NonceVoided(nonce);
    }

    function verifySignature(address _user, string calldata _nonce, bytes memory _signature) internal returns (bool) {
        LendOperationStorage storage $ = _getLendOperationStorage();

        if ($.usedNonces[_nonce]) {
            return false;
        }

        bytes32 messageHash = keccak256(abi.encodePacked(address(this), block.chainid, _user, _nonce));
        bytes32 ethSignedMessageHash = computeEthSignedHash(messageHash);
        address recovered = recoverSigner(ethSignedMessageHash, _signature);
        bool isValid = recovered == $.backendSigner;

        if (isValid) {
            $.usedNonces[_nonce] = true;
        }

        return isValid;
    }

    function computeEthSignedHash(bytes32 messageHash) internal pure returns (bytes32 signedHash) {
        return keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", messageHash));
    }

    function splitSignature(bytes memory sig) internal pure returns (bytes32 r, bytes32 s, uint8 v) {
        if (sig.length != 65) revert InvalidSignatureLength();
        assembly {
            r := mload(add(sig, 32))
            s := mload(add(sig, 64))
            v := byte(0, mload(add(sig, 96)))
        }
    }

    function recoverSigner(bytes32 ethSignedMessageHash, bytes memory signature) internal pure returns (address) {
        (bytes32 r, bytes32 s, uint8 v) = splitSignature(signature);
        return ecrecover(ethSignedMessageHash, v, r, s);
    }

    function transfer(address to, uint256 value) public override returns (bool) {
        address owner = _msgSender();

        require(whitelisted(owner), "Source address is not whitelisted");
        require(whitelisted(to), "Destination address is not whitelisted");

        _transfer(owner, to, value);
        return true;
    }

    function transferFrom(address from, address to, uint256 value) public override returns (bool) {
        require(whitelisted(from), "Source address is not whitelisted");
        require(whitelisted(to), "Destination address is not whitelisted");

        address spender = _msgSender();
        _spendAllowance(from, spender, value);
        _transfer(from, to, value);
        return true;
    }

    /**
     * LZ functions ***
     */

    /**
     * @dev Retrieves the address of the underlying ERC20 implementation.
     * @return The address of the OFT token.
     *
     * @dev In the case of OFT, address(this) and erc20 are the same contract.
     */
    function token() public view returns (address) {
        return address(this);
    }

    /**
     * @notice Indicates whether the OFT contract requires approval of the 'token()' to send.
     * @return requiresApproval Needs approval of the underlying token implementation.
     *
     * @dev In the case of OFT where the contract IS the token, approval is NOT required.
     */
    function approvalRequired() external pure virtual returns (bool) {
        return false;
    }

    /**
     * @dev Executes the send operation.
     * @param _sendParam The parameters for the send operation.
     * @param _fee The calculated fee for the send() operation.
     *      - nativeFee: The native fee.
     *      - lzTokenFee: The lzToken fee.
     * @param _refundAddress The address to receive any excess funds.
     * @return msgReceipt The receipt for the send operation.
     * @return oftReceipt The OFT receipt information.
     *
     * @dev MessagingReceipt: LayerZero msg receipt
     *  - guid: The unique identifier for the sent message.
     *  - nonce: The nonce of the sent message.
     *  - fee: The LayerZero fee incurred for the message.
     */
    function send(SendParam calldata _sendParam, MessagingFee calldata _fee, address _refundAddress)
        external
        payable
        override
        returns (MessagingReceipt memory msgReceipt, OFTReceipt memory oftReceipt)
    {
        address to = address(uint160(uint256(_sendParam.to)));
        require(whitelisted(to), "Destination user is not whitelisted");

        (uint256 amountSentLd, uint256 amountReceivedLd) =
            _debit(_msgSender(), _sendParam.amountLD, _sendParam.minAmountLD, _sendParam.dstEid);

        (bytes memory message, bytes memory options) = _buildMsgAndOptions(_sendParam, amountReceivedLd);

        msgReceipt = _lzSend(_sendParam.dstEid, message, options, _fee, _refundAddress);
        oftReceipt = OFTReceipt(amountSentLd, amountReceivedLd);
        emit OFTSent(msgReceipt.guid, _sendParam.dstEid, _msgSender(), amountSentLd, amountReceivedLd);
    }

    /**
     * @dev Burns tokens from the sender's specified balance.
     * @param _from The address to debit the tokens from.
     * @param _amountLd The amount of tokens to send in local decimals.
     * @param _minAmountLd The minimum amount to send in local decimals.
     * @param _dstEid The destination chain ID.
     * @return amountSentLd The amount sent in local decimals.
     * @return amountReceivedLd The amount received in local decimals on the remote.
     */
    function _debit(address _from, uint256 _amountLd, uint256 _minAmountLd, uint32 _dstEid)
        internal
        virtual
        override
        returns (uint256 amountSentLd, uint256 amountReceivedLd)
    {
        require(whitelisted(_from), "User is not whitelisted");
        (amountSentLd, amountReceivedLd) = _debitView(_amountLd, _minAmountLd, _dstEid);

        // @dev In NON-default OFT, amountSentLD could be 100, with a 10% fee, the amountReceivedLD amount is 90,
        // therefore amountSentLD CAN differ from amountReceivedLD.

        // @dev Default OFT burns on src.
        _burn(_from, amountSentLd);
    }

    /**
     * @dev Credits tokens to the specified address.
     * @param _to The address to credit the tokens to.
     * @param _amountLd The amount of tokens to credit in local decimals.
     * @dev _srcEid The source chain ID.
     * @return amountReceivedLd The amount of tokens ACTUALLY received in local decimals.
     */
    function _credit(address _to, uint256 _amountLd, uint32 /*_srcEid*/ )
        internal
        virtual
        override
        returns (uint256 amountReceivedLd)
    {
        if (_to == address(0x0)) _to = address(0xdead); // _mint(...) does not support address(0x0)
        _getLendOperationStorage().whitelisted[_to] = true;
        // @dev Default OFT mints on dst.
        _mint(_to, _amountLd);
        // @dev In the case of NON-default OFT, the _amountLD MIGHT not be == amountReceivedLD.
        return _amountLd;
    }

    function sharedDecimals() public pure override returns (uint8) {
        return DECIMALS;
    }

    function batchSetPeers(uint32[] calldata _eids, bytes32[] calldata _peers) external onlyOwner {
        require(_eids.length == _peers.length, "Length mismatch");
        for (uint256 i = 0; i < _eids.length; i++) {
            setPeer(_eids[i], _peers[i]);
        }
    }
}
