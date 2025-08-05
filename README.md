# 🌱 Carbon Quest - Proof-of-Impact for Eco Actions

## 🌍 Overview

Carbon Quest is a revolutionary blockchain-based platform that tracks, verifies, and rewards environmental actions. Build your green reputation on-chain and earn carbon credits for real eco-impact! 

## ✨ Features

- 🌳 **Action Logging**: Register eco-friendly actions (tree planting, solar energy, recycling, etc.)
- ✅ **Verification System**: Oracle-based verification for high-impact actions
- 🏆 **Impact Tokens**: Earn points and carbon credits for verified actions
- 📊 **Green Reputation**: Build your on-chain environmental credibility score
- 🔄 **Carbon Trading**: Transfer carbon credits between users
- 🎯 **Leaderboard**: Global scoreboard for environmental champions
- 🛒 **Carbon Marketplace**: Buy and sell carbon credits with STX at market prices

## 🚀 Supported Eco Actions

| Action Type | 🎯 Base Points | 🌿 Carbon Credits | ✅ Verification Required |
|-------------|----------------|-------------------|-------------------------|
| 🌳 Tree Planting | 100 | 50 | Yes |
| ☀️ Solar Energy | 75 | 40 | Yes |
| ♻️ Recycling | 25 | 10 | No |
| 🚴 Bike Commute | 20 | 8 | No |
| ⚡ Energy Saving | 30 | 15 | No |

## 📋 Contract Functions

### 🔧 Setup Functions
- `initialize-contract()` - Initialize the contract with predefined action types
- `add-verifier(verifier)` - Add authorized verifiers (owner only)
- `remove-verifier(verifier)` - Remove verifiers (owner only)

### 🌿 Core Functions
- `register-eco-action(action-type, multiplier)` - Register a new eco action
- `verify-action(action-id, verification-hash)` - Verify an action (verifiers only)
- `transfer-carbon-credits(recipient, amount)` - Transfer carbon credits
- `redeem-impact-tokens(amount)` - Redeem impact tokens (requires 50+ reputation)

### 🛒 Marketplace Functions
- `create-marketplace-listing(amount, price-per-credit, duration-blocks)` - List carbon credits for sale
- `cancel-marketplace-listing(listing-id)` - Cancel your listing and get credits back
- `purchase-from-marketplace(listing-id)` - Buy carbon credits with STX

### 📖 Read Functions
- `get-action(action-id)` - Get action details
- `get-user-profile(user)` - Get user's complete profile
- `get-leaderboard-score(user)` - Get user's leaderboard ranking
- `get-total-actions()` - Get total registered actions
- `get-total-carbon-credits()` - Get total carbon credits in circulation
- `get-marketplace-listing(listing-id)` - Get marketplace listing details
- `get-marketplace-stats()` - Get trading volume and platform metrics
- `is-listing-active(listing-id)` - Check if listing is active and not expired

## 💻 Usage Examples

### Register an Eco Action
```clarity
(contract-call? .carbon-quest register-eco-action "tree-planting" u5)
```

### Verify an Action (as verifier)
```clarity
(contract-call? .carbon-quest verify-action u1 0x1234567890abcdef)
```

### Transfer Carbon Credits
```clarity
(contract-call? .carbon-quest transfer-carbon-credits 'SP2ABC...XYZ u25)
```

### Check Your Profile
```clarity
(contract-call? .carbon-quest get-user-profile tx-sender)
```

### List Carbon Credits for Sale
```clarity
(contract-call? .carbon-quest create-marketplace-listing u100 u50 u1440)
```

### Buy Carbon Credits
```clarity
(contract-call? .carbon-quest purchase-from-marketplace u1)
```

## 🏗️ Getting Started

1. **Deploy Contract**: Deploy to Stacks testnet/mainnet
2. **Initialize**: Call `initialize-contract()` as contract owner
3. **Add Verifiers**: Add trusted verifiers for action validation
4. **Start Acting**: Users can register eco actions and start earning!

## 🔒 Security Features

- Owner-only administrative functions
- Verifier authorization system
- Reputation-based token redemption
- Action verification requirements for high-impact activities

## 🎯 Reputation System

Reputation Score = (Verified Actions / Total Actions) × 100

Higher reputation unlocks advanced features like token redemption and priority verification.

## 🌟 Impact Metrics

- **Total Environmental Actions**: Tracked on-chain
- **Carbon Credits Generated**: Real environmental impact measurement
- **User Reputation Scores**: Trustworthiness indicator
- **Global Leaderboard**: Competitive environmental action

## 🤝 Contributing

Ready to make the world greener? Start by:
1. Registering eco actions 🌱
2. Getting your actions verified ✅
3. Building your green reputation 📈
4. Trading carbon credits 💚

---

*Building a sustainable future, one action at a time* 🌍💚
