// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/**
 * @title HygieneKitDistribution
 * @dev Smart contract for managing hygiene kit assembly and distribution program
 */
contract HygieneKitDistribution {
    
    struct HygieneKit {
        uint256 id;
        address assembler;
        uint256 assemblyTimestamp;
        bool isDistributed;
        address recipient;
        uint256 distributionTimestamp;
        string location;
    }
    
    struct Volunteer {
        bool isRegistered;
        uint256 kitsAssembled;
        uint256 kitsDistributed;
        uint256 registrationTimestamp;
    }
    
    mapping(uint256 => HygieneKit) public hygieneKits;
    mapping(address => Volunteer) public volunteers;
    mapping(address => bool) public authorizedDistributors;
    
    uint256 public totalKitsAssembled;
    uint256 public totalKitsDistributed;
    uint256 private nextKitId;
    address public admin;
    
    event VolunteerRegistered(address indexed volunteer, uint256 timestamp);
    event KitAssembled(uint256 indexed kitId, address indexed assembler, string location);
    event KitDistributed(uint256 indexed kitId, address indexed recipient, address indexed distributor);
    event DistributorAuthorized(address indexed distributor);
    
    modifier onlyAdmin() {
        require(msg.sender == admin, "Only admin can perform this action");
        _;
    }
    
    modifier onlyRegisteredVolunteer() {
        require(volunteers[msg.sender].isRegistered, "Must be registered volunteer");
        _;
    }
    
    modifier onlyAuthorizedDistributor() {
        require(authorizedDistributors[msg.sender] || msg.sender == admin, "Not authorized to distribute");
        _;
    }
    
    constructor() {
        admin = msg.sender;
        nextKitId = 1;
        authorizedDistributors[admin] = true;
    }
    
    /**
     * @dev Register as a volunteer for the hygiene kit program
     */
    function registerVolunteer() external {
        require(!volunteers[msg.sender].isRegistered, "Already registered");
        
        volunteers[msg.sender] = Volunteer({
            isRegistered: true,
            kitsAssembled: 0,
            kitsDistributed: 0,
            registrationTimestamp: block.timestamp
        });
        
        emit VolunteerRegistered(msg.sender, block.timestamp);
    }
    
    /**
     * @dev Assemble a new hygiene kit and record it on the blockchain
     * @param _location Location where the kit was assembled
     */
    function assembleKit(string memory _location) external onlyRegisteredVolunteer {
        uint256 kitId = nextKitId;
        
        hygieneKits[kitId] = HygieneKit({
            id: kitId,
            assembler: msg.sender,
            assemblyTimestamp: block.timestamp,
            isDistributed: false,
            recipient: address(0),
            distributionTimestamp: 0,
            location: _location
        });
        
        volunteers[msg.sender].kitsAssembled++;
        totalKitsAssembled++;
        nextKitId++;
        
        emit KitAssembled(kitId, msg.sender, _location);
    }
    
    /**
     * @dev Distribute a hygiene kit to a recipient
     * @param _kitId ID of the kit to distribute
     * @param _recipient Address of the recipient (can be zero address for anonymous distribution)
     */
    function distributeKit(uint256 _kitId, address _recipient) external onlyAuthorizedDistributor {
        require(_kitId > 0 && _kitId < nextKitId, "Invalid kit ID");
        require(!hygieneKits[_kitId].isDistributed, "Kit already distributed");
        
        hygieneKits[_kitId].isDistributed = true;
        hygieneKits[_kitId].recipient = _recipient;
        hygieneKits[_kitId].distributionTimestamp = block.timestamp;
        
        if (volunteers[msg.sender].isRegistered) {
            volunteers[msg.sender].kitsDistributed++;
        }
        
        totalKitsDistributed++;
        
        emit KitDistributed(_kitId, _recipient, msg.sender);
    }
    
    /**
     * @dev Authorize a new distributor (admin only)
     * @param _distributor Address to authorize as distributor
     */
    function authorizeDistributor(address _distributor) external onlyAdmin {
        require(_distributor != address(0), "Invalid address");
        authorizedDistributors[_distributor] = true;
        emit DistributorAuthorized(_distributor);
    }
    
    /**
     * @dev Get program statistics
     * @return assembled Total kits assembled
     * @return distributed Total kits distributed
     * @return available Available kits for distribution
     */
    function getProgramStats() external view returns (uint256 assembled, uint256 distributed, uint256 available) {
        return (totalKitsAssembled, totalKitsDistributed, totalKitsAssembled - totalKitsDistributed);
    }
}
