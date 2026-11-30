// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

// Interface for ABI generation and testing only
interface ILendFactory {
    event OperationStarted(uint256 indexed operationId);
    event OperationCreated(address indexed opToken, uint256 indexed operationId, uint256 totalShares);
    event OperationPaused(uint256 indexed operationId);
    event OperationResumed(uint256 indexed operationId);
    event OperationCanceled(uint256 indexed operationId);
    event OperationFinished(uint256 indexed operationId, uint256 indexed amountRaisedEuro);
    event OpLendPeerAdded(
        uint256 indexed operationId, uint32 chainId, uint32 indexed lzEndpointId, bytes32 indexed peerAddress
    );
    event Refunded(
        address indexed investor,
        uint256 indexed operationId,
        uint256 indexed usdcAmount,
        uint256 eurcAmount,
        uint256 sharesRefunded
    );
    event InvestedFiat(
        address indexed investor, address indexed opLendDestination, uint256 indexed operationId, uint256 sharesBought
    );
    event RefundedFiat(
        address indexed investor, address indexed opLendHolder, uint256 indexed operationId, uint256 sharesRefunded
    );
    event Invested(
        address indexed investor,
        uint256 indexed operationId,
        address indexed asset,
        uint256 usdcAmount,
        uint256 sharesBought
    );
    event OpLendImplementationUpdated(address indexed implementation);
    event FundingWithdrawn(uint256 indexed operationId, uint256 usdcAmount, uint256 eurcAmount);
    event NonceVoided(string nonce);

    error UserBlacklisted();
    error OpNotExist();
    error OpNotStarted();
    error OpFinished();
    error OpNotFinished();
    error OpPaused();
    error OpCanceled();
    error TooManyShares();
    error ZeroShares();
    error InputCannotBeZero();
    error InsufficientAllowance();
    error InvalidSignature();
    error TransferFailed();
    error AlreadyWithdrawn();
    error InvalidSignatureLength();
    error NonceAlreadyUsed();
    error InsufficientEscrow();
    error InsufficientShareBalance();
    error OpLendImplementationNotSet();

    struct Operation {
        address opToken;
        uint256 totalShares;
        uint256 eurPerShares;
        string opName;
    }

    struct RefundEntry {
        address user;
        uint256 sharesToBurn;
        uint256 usdcToRefund;
        uint256 eurcToRefund;
    }

    // Admin facet

    function refundUser(uint256 id, address user, uint256 sharesToBurn, uint256 usdcToRefund, uint256 eurcToRefund)
        external;
    function batchRefundUsers(uint256 id, RefundEntry[] calldata entries) external;
    function fiatRefund(uint256 id, address user, address opLendHolder, uint256 sharesAmount) external;
    function updateOracleAddress(address newOracleAddress) external;
    function setEurcAddress(address eurcAddress) external;
    function updateBackendSigner(address newBackendSigner) external;
    function updateOpLendImplementation(address newImplementation) external;
    function setOpLendPeer(uint256 id, uint32 chainId, uint32 lzEndpointId, bytes32 peerAddress) external;
    function blacklist(address user, bool state) external;
    function withdrawUsdc(uint256 id, address destination) external;
    function opLendWhitelistUser(uint256 opId, address user, bool state) external;
    function opLendVoidNonce(uint256 opId, string calldata nonce) external;
    function voidNonce(string calldata nonce, bytes calldata signature) external;
    function opLendUpdateBackendSigner(uint256 opId, address newSigner) external;
    function opLendAdminBurn(uint256 opId, address user, uint256 value) external;
    function batchSetOpLendPeers(
        uint256[] calldata ids,
        uint32[] calldata chainIds,
        uint32[] calldata lzEids,
        bytes32[] calldata peers
    ) external;

    // Getters facet

    function usdc() external view returns (address);
    function operationCount() external view returns (uint256);
    function operations(uint256 id) external view returns (Operation memory);
    function fundingProgress(uint256 id) external view returns (uint256);
    function usdcRaised(uint256 id) external view returns (uint256);
    function fundingPaused(uint256 id) external view returns (bool);
    function operationStarted(uint256 id) external view returns (bool);
    function usdcWithdrawn(uint256 id) external view returns (bool);
    function operationCanceled(uint256 id) external view returns (bool);
    function usdcRaisedPerClient(uint256 id, address user) external view returns (uint256);
    function blacklisted(address user) external view returns (bool);
    function eurc() external view returns (address);
    function eurcRaised(uint256 id) external view returns (uint256);
    function eurcRaisedPerClient(uint256 id, address user) external view returns (uint256);
    function opLendBeacon() external view returns (address);

    // Invest facet

    function invest(uint256 id, uint256 sharesAmount, string calldata nonce, bytes calldata signature) external;
    function investAndBridge(
        uint256 id,
        uint256 sharesAmount,
        string calldata nonce,
        bytes calldata signature,
        uint32 lzEndpointId
    ) external payable;
    function investEur(uint256 id, uint256 sharesAmount, string calldata nonce, bytes calldata signature) external;
    function investEurAndBridge(
        uint256 id,
        uint256 sharesAmount,
        string calldata nonce,
        bytes calldata signature,
        uint32 lzEndpointId
    ) external payable;
    function getAmountIn(uint256 id, uint256 sharesAmount) external view returns (uint256 usdcCost);
    function getAmountInEur(uint256 id, uint256 sharesAmount) external view returns (uint256 eurcCost);
    function getAmountOut(uint256 id, uint256 usdcAmount) external view returns (uint256 sharesAmount);
    function getAmountOutEur(uint256 id, uint256 eurcAmount) external view returns (uint256 sharesAmount);
    function fiatInvest(
        uint256 id,
        uint256 sharesAmount,
        address user,
        address opLendHolder,
        string calldata nonce,
        bytes calldata signature
    ) external;

    // Operations facet

    function createOperation(string calldata opName, uint256 totalShares, uint256 eurPerShares)
        external
        returns (address);
    function isOperationFinished(uint256 id) external view returns (bool);
    function getOperation(uint256 id) external view returns (Operation memory);
    function cancelOperation(uint256 id) external;
    function startOperation(uint256 id) external;
    function pauseFunding(uint256 id, bool state) external;

    // Ownership facet

    function transferOwnership(address _newOwner) external;
    function owner() external view returns (address);
}
