# ♻️ Waste-to-Energy Credits Smart Contract

> 🌱 Converting waste into tradable energy credits on the Stacks blockchain

## 🎯 Overview

The Waste-to-Energy Credits smart contract enables waste processing facilities to generate tradable energy credits based on their waste processing activities. This creates an incentive system for sustainable waste management while establishing a marketplace for environmental credits.

## ✨ Features

### 🏭 Facility Management
- **Register Facilities**: Authorize waste processing facilities with capacity and efficiency ratings
- **Track Performance**: Monitor total waste processed and credits generated per facility
- **Activity Control**: Enable/disable facility operations

### 🗑️ Waste Processing
- **Multi-Type Support**: Process organic, plastic, paper, metal, and mixed waste types
- **Energy Calculation**: Automatic energy output calculation based on facility efficiency
- **Credit Generation**: Convert energy output to tradable credits (1 credit per 100 energy units)
- **Verification System**: Owner can verify processing records for authenticity

### 💰 Credit Trading
- **Create Sell Orders**: List credits for sale at specified prices
- **Buy Credits**: Purchase credits from active sell orders using STX
- **Cancel Orders**: Withdraw sell orders and reclaim credits
- **Transfer Credits**: Direct peer-to-peer credit transfers

### 🔄 Credit Management
- **Balance Tracking**: Monitor credit balances for all accounts
- **Redemption**: Remove credits from circulation
- **Statistics**: View total credits issued and energy generated

## 🚀 Getting Started

### Prerequisites
- [Clarinet](https://docs.hiro.so/stacks/clarinet) installed
- Node.js for running tests

### Installation

```bash
clone this repository
cd Waste-to-Energy-Credits
clarinet check
```

### 🧪 Running Tests

```bash
npm install
npm test
```

## 📋 Usage Examples

### 1. Register a Facility (Owner Only)

```clarity
(contract-call? .Waste-to-Energy-Credits register-facility 
    "Green Energy Plant" 
    u1000 
    u85)
```

**Parameters:**
- `name`: Facility name (max 50 characters)
- `capacity`: Processing capacity in units
- `efficiency-rating`: Efficiency percentage (1-100)

### 2. Process Waste and Generate Credits

```clarity
(contract-call? .Waste-to-Energy-Credits process-waste 
    "organic" 
    u500)
```

**Parameters:**
- `waste-type`: One of "organic", "plastic", "paper", "metal", "mixed"
- `amount`: Amount of waste processed in units

### 3. Create a Sell Order

```clarity
(contract-call? .Waste-to-Energy-Credits create-sell-order 
    u100 
    u1000)
```

**Parameters:**
- `credits-amount`: Number of credits to sell
- `price-per-credit`: Price in microSTX per credit

### 4. Buy Credits

```clarity
(contract-call? .Waste-to-Energy-Credits buy-credits 
    u1 
    u50)
```

**Parameters:**
- `order-id`: ID of the sell order
- `credits-amount`: Number of credits to purchase

### 5. Transfer Credits

```clarity
(contract-call? .Waste-to-Energy-Credits transfer-credits 
    'SP1ABCDEF... 
    u25)
```

**Parameters:**
- `recipient`: Principal address of the recipient
- `amount`: Number of credits to transfer

## 🔍 Read-Only Functions

### Check Credit Balance
```clarity
(contract-call? .Waste-to-Energy-Credits get-credit-balance 'SP1ABCDEF...)
```

### Get Facility Information
```clarity
(contract-call? .Waste-to-Energy-Credits get-facility-info 'SP1ABCDEF...)
```

### View Contract Statistics
```clarity
(contract-call? .Waste-to-Energy-Credits get-contract-stats)
```

### Check Processing Record
```clarity
(contract-call? .Waste-to-Energy-Credits get-processing-record u1)
```

### View Trading Order
```clarity
(contract-call? .Waste-to-Energy-Credits get-trading-order u1)
```

## 🎛️ Contract Parameters

### Supported Waste Types
- `"organic"` - Organic waste materials
- `"plastic"` - Plastic waste materials  
- `"paper"` - Paper and cardboard waste
- `"metal"` - Metal waste materials
- `"mixed"` - Mixed waste types

### Credit Calculation
- **Energy Output** = Waste Amount × Facility Efficiency Rating
- **Credits Awarded** = Energy Output ÷ 100

Example: 500 units of waste × 85% efficiency = 42,500 energy units = 425 credits

## ⚠️ Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_NOT_AUTHORIZED | Caller not authorized for this action |
| u101 | ERR_INVALID_AMOUNT | Invalid or zero amount provided |
| u102 | ERR_INSUFFICIENT_BALANCE | Insufficient credit balance |
| u103 | ERR_FACILITY_NOT_REGISTERED | Facility not registered |
| u104 | ERR_FACILITY_ALREADY_REGISTERED | Facility already exists |
| u105 | ERR_INVALID_WASTE_TYPE | Unsupported waste type |
| u106 | ERR_ORDER_NOT_FOUND | Trading order doesn't exist |
| u107 | ERR_ORDER_ALREADY_FILLED | Order inactive or completed |
| u108 | ERR_INSUFFICIENT_CREDITS | Not enough credits for operation |
| u109 | ERR_INVALID_PRICE | Invalid price specified |

## 🔒 Security Features

- **Owner Authorization**: Critical functions restricted to contract owner
- **Input Validation**: All inputs validated for type and range
- **Balance Checks**: Prevents overdrafts and invalid transfers
- **State Consistency**: Atomic operations maintain data integrity
- **Verification System**: Manual verification of processing records

## 🌍 Environmental Impact

This smart contract promotes:
- ♻️ **Waste Reduction**: Incentivizes proper waste processing
- 🔋 **Clean Energy**: Rewards energy generation from waste
- 💚 **Sustainability**: Creates economic value from environmental actions
- 📈 **Transparency**: Immutable record of environmental contributions

## 🤝 Contributing

Contributions are welcome! Please:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request

## 📄 License

This project is open source and available under the [MIT License](LICENSE).

---

**Built with 💚 for a sustainable future**

# Waste-to-Energy Credits

