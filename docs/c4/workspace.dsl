workspace "CryptoPaymentGateway" "Non-custodial cryptocurrency payments for vendor applications." {
    !identifiers hierarchical

    // Context relationships are explicit so both views can use their own labels.
    !impliedRelationships false
    model {
        customer = person "Customer" "Buys goods or services and pays from a compatible wallet."
        vendor = person "Vendor" "Supplies wallet xpubs and reviews payment statistics."

        gateway = softwareSystem "CryptoPaymentGateway" "Hosts checkout for each order and tracks payments sent directly to the vendor."

        app = softwareSystem "Vendor Application" "Manages orders and redirects customers to the hosted checkout." "External"
        nodes = softwareSystem "Blockchain Nodes" "Provide blocks and transaction data directly from blockchain networks." "External"
        explorers = softwareSystem "Blockchain Explorers" "Index transfers by address. Used to detect payments on selected networks." "External"
        rates = softwareSystem "Exchange Rate Supplier" "Provides exchange rates for supported currency pairs." "External"

        customer -> app "Places an order and selects crypto payment"
        customer -> gateway "Views the address, network, amount and payment status"
        vendor -> gateway "Connects apps, sets limits and monitors payments"
        app -> gateway "Creates a payment request and queries its status"
        gateway -> app "Sends payment status updates via webhook"

        // The network determines how payments are detected: scan blocks via a node
        // or query an explorer by address. Explorers also support additional lookups.
        // The gateway does not sign or broadcast transactions.
        gateway -> nodes "Detects incoming payments in new blocks"
        gateway -> explorers "Looks up transfers and detects payments on selected networks"
        gateway -> rates "Requests rates to calculate the crypto amount"

        !element gateway {
            // An edge NGINX routes API calls to a single Spring Boot instance.
            // A second NGINX serves two separate static bundles. Each SPA runs in the browser.
            payment = container "Payment Page" "Shows the network, amount, address and payment status for one order." "Angular SPA" "Web"
            portal = container "Vendor Portal" "Manages apps, wallet settings and limits. Shows payment statistics." "Angular SPA" "Web"
            backend = container "Payment Backend" "Derives payment addresses, tracks confirmations and sends webhooks." "Java, Spring Boot, Spring Security" "Backend"
            // PostgreSQL and the integration protocols are working assumptions.
            db = container "Payment Database" "Stores vendor settings, xpubs, orders and payment records." "PostgreSQL" "Store"
            cache = container "Cache" "Holds temporary copies of data that the backend can rebuild." "Redis" "Store"
        }

        // One Spring Boot runtime handles the API, blockchain monitoring, scheduled rate updates and webhook delivery.
        customer -> gateway.payment "Views payment details and status" "HTTPS"
        vendor -> gateway.portal "Configures apps and reviews payments" "HTTPS"
        gateway.payment -> gateway.backend "Fetches order details and payment status" "HTTPS/JSON"
        gateway.portal -> gateway.backend "Updates settings and requests statistics" "HTTPS/JSON"
        // Client certificate authentication applies to the vendor API. The verification point is unspecified.
        app -> gateway.backend "Creates payment requests and checks status" "HTTPS/JSON, client certificate"
        gateway.backend -> app "Sends payment status webhooks" "HTTPS POST"
        gateway.backend -> gateway.db "Reads and writes persistent data" "SQL/JDBC"
        gateway.backend -> gateway.cache "Reads and updates cached values" "Redis protocol"
        gateway.backend -> nodes "Scans blocks for payments and tracks confirmations" "RPC"
        gateway.backend -> explorers "Checks address history and fetches transaction details" "HTTPS"
        gateway.backend -> rates "Refreshes exchange rates on a schedule" "HTTPS"
    }

    views {
        systemContext gateway "PaymentContext" {
            title "CryptoPaymentGateway | System Context"
            include *
            autoLayout lr 195 140
        }

        container gateway "PaymentContainers" {
            title "CryptoPaymentGateway | Containers"
            description "One Spring Boot instance serves both Angular apps and the vendor API. One NGINX routes requests and another serves static files."
            include *
            exclude "relationship.source==customer && relationship.destination==app"
            // Manual container layout is stored in the companion workspace.json.
        }

        styles {
            element "Web" {
                shape WebBrowser
                background #1766a3
                stroke #114582
            }
            element "Backend" {
                background #123f7b
                stroke #0a315e
                width 560
                height 335
            }
            element "Store" {
                shape Cylinder
                background #246483
                stroke #1a506c
                height 310
            }
            element "Boundary" {
                color #254d77
                stroke #6286aa
                strokeWidth 4
            }
            element "Element" {
                color #ffffff
                fontSize 26
                width 490
                height 265
                shape RoundedBox
            }
            element "Software System" {
                background #1555a0
                stroke #114582
            }
            element "External" {
                background #485e72
                stroke #364b60
            }
            element "Person" {
                shape Person
                background #09695e
                stroke #07554c
                height 350
            }
            relationship "Relationship" {
                color #324b62
                fontSize 26
                width 325
                thickness 3
                dashed false
            }
        }
    }
}
