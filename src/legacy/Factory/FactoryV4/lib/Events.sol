// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

library Events {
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
}
