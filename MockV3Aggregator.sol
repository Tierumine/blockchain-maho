pragma solidity ^0.8.20;

contract MockV3Aggregator {
    int256 private answer;
    constructor(int256 _initialAnswer) { answer = _initialAnswer; }
    function latestRoundData() external view returns (uint80, int256, uint256, uint256, uint80) {
        return (1, answer, 0, 0, 1);
    }
}