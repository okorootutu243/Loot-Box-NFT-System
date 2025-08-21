# 🎁 Loot Box NFT System

A provably fair loot box NFT system built on Stacks blockchain using Clarity smart contracts. Create, purchase, and open randomized NFT loot boxes with guaranteed rewards! 🎰

## ✨ Features

- 🎯 **Provably Fair Randomness**: Uses Stacks blockchain data for transparent randomness
- 🏆 **Multiple Rarity Tiers**: Common (60%), Rare (25%), Epic (12%), Legendary (3%)
- 💰 **STX Rewards**: Each opened box provides STX rewards based on rarity
- 🎨 **NFT Ownership**: Full SIP009-compliant NFT implementation
- 🔒 **Secure**: Owner-controlled pricing and fund management

## 🎮 How to Use

### 1. Create a Loot Box
```clarity
(contract-call? .Loot-Box-NFT-System create-loot-box)
```
- Costs 1 STX (default price)
- Mints a new unopened loot box NFT
- Returns the box ID

### 2. Open Your Loot Box
```clarity
(contract-call? .Loot-Box-NFT-System open-loot-box u1)
```
- Only the box owner can open it
- Reveals rarity and metadata
- Awards STX rewards automatically

### 3. Preview Box Contents (Optional)
```clarity
(contract-call? .Loot-Box-NFT-System get-random-preview u1)
```
- See predicted rarity before opening
- Helps with decision making

## 🏆 Rarity System & Rewards

| Rarity | Probability | STX Reward |
|--------|-------------|------------|
| 🟢 Common | 60% | 0.1 STX |
| 🔵 Rare | 25% | 0.5 STX |
| 🟣 Epic | 12% | 2 STX |
| 🟡 Legendary | 3% | 10 STX |

## 📋 Contract Functions

### Read-Only Functions
- `get-last-token-id()` - Get current token ID counter
- `get-owner(token-id)` - Get NFT owner
- `get-token-metadata(token-id)` - Get NFT metadata
- `get-loot-box-info(box-id)` - Get box creation details
- `get-loot-box-price()` - Current box price
- `get-random-preview(box-id)` - Preview box contents

### Public Functions
- `create-loot-box()` - Purchase and mint new loot box
- `open-loot-box(box-id)` - Open box and claim rewards
- `transfer(token-id, sender, recipient)` - Transfer NFT ownership

### Owner Functions
- `set-loot-box-price(new-price)` - Update box price
- `set-contract-owner(new-owner)` - Transfer ownership
- `withdraw-funds(amount)` - Withdraw contract funds

## 🚀 Deployment

1. **Deploy with Clarinet**:
   ```bash
   clarinet deploy --network testnet
   ```

2. **Test locally**:
   ```bash
   clarinet test
   ```

## 🔧 Development

Built with:
- **Clarity** smart contract language
- **Clarinet** development framework
- **SIP009** NFT standard compliance

## 🎲 Randomness Source

The contract generates provably fair randomness using:
- Previous block hash
- Current block height  
- Transaction sender
- Box ID

This ensures each box opening is unique and unpredictable while remaining verifiable on-chain.

## 🛡️ Security Features

- Owner-only administrative functions
- Ownership verification for box opening
- Protection against double-opening
- Secure fund withdrawal mechanism

## 📜 License

MIT License - Feel free to use and modify for your projects!

---

*Happy hunting! May the odds be ever in your favor* 🍀
