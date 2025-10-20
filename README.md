# Project Material Calculator

A comprehensive smart contract system for calculating materials needed for DIY projects with cost estimation capabilities. Built on the Stacks blockchain using Clarity smart contracts.

## Overview

The Project Material Calculator provides two core functionalities:
- **Material Estimation**: Calculate quantities of materials needed based on project dimensions
- **Cost Calculation**: Estimate total project cost with current material prices

## Smart Contracts

### 1. Material Estimator Contract
- Calculates material quantities based on project dimensions
- Supports various project types (flooring, painting, fencing, etc.)
- Handles different material types and their specific calculation formulas
- Provides waste factor calculations for accurate estimates

### 2. Cost Calculator Contract
- Manages material price data
- Calculates total project costs including labor and materials
- Supports price updates and historical price tracking
- Provides cost breakdowns by material type

## Features

- **Accurate Calculations**: Precise material quantity calculations based on industry standards
- **Cost Transparency**: Clear cost breakdowns with current market prices
- **Waste Factor Integration**: Accounts for material waste in calculations
- **Multiple Project Types**: Supports various DIY project categories
- **Price Management**: Admin functions for updating material prices
- **Historical Tracking**: Maintains calculation history for reference

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet integrated testing

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for interactions
- Basic understanding of Clarity smart contracts

### Installation
1. Clone the repository
2. Navigate to the project directory
3. Run `clarinet check` to verify contracts
4. Deploy to local devnet for testing

### Usage
The contracts provide public functions for:
- Material quantity calculations
- Cost estimations
- Price updates (admin only)
- Project data storage and retrieval

## Contract Architecture

### Material Estimator
- **calculate-materials**: Main function for material calculations
- **get-project-details**: Retrieve stored project information
- **update-material-factors**: Admin function for updating calculation factors

### Cost Calculator
- **calculate-total-cost**: Main function for cost calculations
- **update-material-price**: Admin function for price updates
- **get-price-history**: Retrieve historical price data
- **get-cost-breakdown**: Detailed cost analysis

## Development

### Testing
Run the test suite with:
```bash
clarinet test
```

### Contract Validation
Check contract syntax:
```bash
clarinet check
```

### Deployment
Deploy to testnet:
```bash
clarinet deploy --testnet
```

## Security Considerations

- Admin-only functions protected with proper authorization
- Input validation for all calculation functions
- Safe arithmetic operations to prevent overflow/underflow
- Read-only functions for data access without state changes

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request

## License

This project is open source and available under the MIT License.

## Support

For questions or support, please open an issue in the repository or contact the development team.