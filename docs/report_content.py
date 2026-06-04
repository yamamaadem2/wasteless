"""Graduation report body text — academic prose aligned with AUM template style."""

# Each entry: (paragraph prefix in template, replacement paragraph)
PARA_REPLACEMENTS = [
    # --- Acknowledgement ---
    (
        "We would like to express our sincere gratitude to all those who supported us",
        "We would like to express our sincere gratitude to Dr. Ahmad Al-Daraiseh, our project supervisor, "
        "and to the faculty and staff of the Department of Computer Science at the American University of Madaba "
        "for their guidance, feedback, and support throughout this graduation project.",
    ),
    (
        "We would also like to acknowledge the contributions of our peers",
        "We would also like to acknowledge our classmates and peers who participated in testing the Wasteless "
        "application, shared suggestions on usability, and helped validate the business, customer, and charity workflows.",
    ),
    (
        "Finally, we are deeply grateful to our families",
        "Finally, we are deeply grateful to our families and friends for their patience, encouragement, and "
        "understanding during the design, implementation, and documentation phases of this work.",
    ),
    (
        "This project would not have been possible without the collective guidance",
        "This project would not have been possible without the collective guidance and support of everyone mentioned above.",
    ),
    # --- Abstract (non-technical) ---
    (
        "Food waste is a growing economic and environmental problem, particularly in the retail and",
        "Food waste poses a significant challenge for bakeries, cafés, and restaurants that must plan daily production "
        "without reliable demand signals. This graduation project presents Wasteless, an intelligent food waste reduction "
        "system that connects three types of users—businesses, customers, and charities—through a single mobile platform. "
        "Businesses can manage their product catalog, publish surplus items for discounted sale or donation, and receive "
        "next-day production recommendations based on historical sales. Customers can discover nearby participating businesses, "
        "view available offers, and place orders for pickup or delivery. Charities can browse donation listings, request "
        "multiple items in one submission, and coordinate pickup with participating businesses.",
    ),
    (
        "The solution is implemented as a Flutter application backed by Google Firebase (Authentication",
        "The system is delivered as a cross-platform mobile application supported by a cloud backend and machine learning "
        "for demand forecasting. User accounts are secured through industry-standard authentication, while operational data "
        "and images are stored in managed cloud services. Automated daily jobs analyze sales patterns and generate "
        "recommendations to help businesses reduce overproduction. Map-based location features allow customers to find "
        "surplus food near them. The design supports growth in the number of businesses and users while keeping each role’s "
        "experience focused and easy to use.",
    ),
    (
        "Functional and non-functional requirements were elicited through document analysis, competitive",
        "Requirements were gathered through review of existing surplus-food applications, observation of local business "
        "practices, and iterative development and testing of the prototype. Key functional capabilities include business "
        "registration and catalog management, surplus listing and discounting, customer ordering, charity donation workflows, "
        "sales reporting, and demand prediction. Non-functional requirements emphasize system security, acceptable response times, "
        "usability for staff with limited technical training, and the ability to improve prediction quality as more historical "
        "data is collected over time.",
    ),
    # --- Chapter 1 ---
    (
        "The proposed system is an intelligent food waste reduction platform designed to support sm",
        "The proposed system is an intelligent food waste reduction platform designed to support small and medium-sized "
        "food businesses in optimizing daily production decisions while connecting customers and charities in the same "
        "ecosystem. By analyzing historical sales data and daily operational inputs recorded through the mobile application, "
        "the system predicts product demand, recommends appropriate production quantities, and supports surplus management "
        "through discounted sales and structured donations. A customer-facing interface allows users to discover nearby offers "
        "and place orders, while charity organizations can request and coordinate pickup of donated items. Through continuous "
        "learning from accumulated sales history, the system aims to reduce food waste, improve operational efficiency, and "
        "promote sustainable business practices.",
    ),
    (
        "Food businesses frequently face challenges in determining accurate daily production quanti",
        "Food businesses frequently face challenges in determining accurate daily production quantities due to uncertain and "
        "fluctuating customer demand. Factors such as day-to-day variability, seasonality, product popularity, and business type "
        "make demand difficult to predict using manual estimation or intuition-based methods. As a result, many businesses "
        "overproduce food to avoid shortages, leading to surplus that must be discounted, donated, or discarded.",
    ),
    (
        "Overproduction increases operational costs related to raw materials, labor, energy consump",
        "Overproduction increases operational costs related to raw materials, labor, energy consumption, and waste disposal. "
        "At the same time, underproduction can result in lost sales, reduced customer satisfaction, and reputational damage. "
        "Despite these consequences, many food businesses lack access to intelligent tools that support data-driven production "
        "planning combined with a practical channel for selling or donating surplus.",
    ),
    (
        "Existing solutions often rely on POS integration or require large datasets, making them im",
        "Existing solutions often rely on point-of-sale integration or require large datasets, making them impractical for many "
        "small and medium-sized businesses. There is therefore a need for an accessible, adaptive system that can provide accurate "
        "production recommendations, manage surplus efficiently, connect customers and charities, and improve decision-making "
        "without requiring complex on-premise infrastructure.",
    ),
    (
        "Food businesses in Jordan often face challenges in planning daily production, leading to f",
        "Food businesses in Jordan often face challenges in planning daily production, leading to frequent overproduction or "
        "underproduction. Despite growing awareness of food waste, many restaurants, bakeries, and cafés still rely on manual "
        "estimations or basic spreadsheets. There is no unified, intelligent system that provides predictive demand guidance "
        "tailored to each business while learning from data collected per business. Wasteless addresses this gap through a "
        "mobile platform with role-based access for businesses, customers, and charities.",
    ),
    (
        "The current food production and inventory management landscape in Jordan is fragmented and",
        "The current food production and inventory management landscape in Jordan is fragmented and largely manual. Businesses use "
        "a combination of experience, rough estimates, and basic tools such as Excel sheets or point-of-sale reports to track daily "
        "sales and production. Some businesses adopt general restaurant management or inventory software, which tracks stock levels "
        "and sales but does not provide predictive daily production guidance or a dedicated surplus marketplace with charity coordination.",
    ),
    (
        "No predictive production system: Businesses cannot forecast daily demand for individual pr",
        "No predictive production system: Businesses cannot forecast daily demand for individual products in a way that is "
        "integrated with surplus listing and customer discovery.",
    ),
    (
        "Manual or reactive waste management: Surplus is often identified only after production, le",
        "Manual or reactive waste management: Surplus is often identified only after production, leaving managers to manually "
        "discount, donate, or discard excess without a single coordinated application.",
    ),
    (
        "Limited integration with sales and operational data: Most current systems track sales or i",
        "Limited integration with sales and operational data: Most current systems track sales or inventory separately but do not "
        "combine this information with next-day recommendations and charity donation workflows.",
    ),
    (
        "Not tailored to small or medium enterprises: Existing tools are either generic or require ",
        "Not tailored to small or medium enterprises: Existing tools are either generic or require technical expertise and large "
        "datasets, making them impractical for smaller businesses that need simple mobile workflows.",
    ),
    (
        "These gaps highlight the need for an intelligent, user-friendly system that predicts daily",
        "These gaps highlight the need for an intelligent, user-friendly system that predicts daily demand, adapts to each business, "
        "reduces both surplus and shortages, and includes a direct interface for customers and charities to access remaining food items.",
    ),
    (
        "Internationally, several software platforms have been developed to manage food waste, fore",
        "Internationally, several software platforms have been developed to manage food waste, forecast demand, and optimize inventory "
        "in the food service sector. Examples include Leanpath, Too Good To Go, and enterprise-level ERP demand forecasting tools "
        "such as SAP F&B modules and Oracle NetSuite.",
    ),
    (
        "These platforms generally provide features such as analytics dashboards, historical sales ",
        "These platforms generally provide features such as analytics dashboards, historical sales tracking, inventory monitoring, "
        "and waste reporting. Some also offer predictive analytics, automated alerts, and integration with point-of-sale systems.",
    ),
    (
        "However, despite their strengths, these systems exhibit several limitations when considere",
        "However, despite their strengths, these systems exhibit several limitations when considered in the context of small and "
        "medium-sized food businesses in Jordan:",
    ),
    (
        "Enterprise systems are too complex and costly for SMEs: Platforms like SAP F&B and Oracle ",
        "Enterprise systems are too complex and costly for SMEs: Platforms like SAP F&B and Oracle NetSuite require substantial "
        "financial investment, technical expertise, and extensive historical data, making them impractical for local SMEs.",
    ),
    (
        'Reactive rather than preventive: Tools like "Leanpath" focus on measuring and analyzing wa',
        "Reactive rather than preventive: Tools like Leanpath focus on measuring and analyzing waste after it occurs. Too Good To Go "
        "redistributes surplus food but does not combine per-item demand forecasting with charity donation coordination in one system.",
    ),
    (
        "Market and regulatory mismatch: International systems are designed for large enterprises i",
        "Market and regulatory mismatch: International systems are designed for large enterprises in markets with mature digital "
        "infrastructure. They do not fully align with the operational scale and practices of Jordanian SMEs.",
    ),
    (
        "Table 1 compares current local solutions, international tools, enterprise-level ERP system",
        "Table 1 compares current local solutions, international tools, enterprise-level ERP systems, and the proposed Wasteless system.",
    ),
    (
        "This comparison highlights a clear gap in the market for a locally tailored, affordable, a",
        "This comparison highlights a clear gap for a locally tailored, affordable, and user-friendly system that combines "
        "predictive production guidance, surplus sales, and charity donations.",
    ),
    (
        "Provide accurate daily production recommendations,",
        "Provide accurate daily production recommendations based on historical sales and calendar factors.",
    ),
    (
        "Minimize surplus and underestimation,",
        "Minimize surplus and underestimation through timely listing, discounting, and donation options.",
    ),
    (
        "Support sustainable food business operations, and",
        "Support sustainable food business operations through reporting and waste-related metrics.",
    ),
    (
        "Offer a direct interface for customers to order or pick up remaining food, further reducin",
        "Offer a direct interface for customers to order or pick up remaining food, further reducing waste and creating additional revenue.",
    ),
    (
        "The primary aim of this project is to develop an intelligent food waste reduction system t",
        "The primary aim of this project is to develop and implement Wasteless, an intelligent food waste reduction system that "
        "supports small and medium-sized food businesses while engaging customers and charities.",
    ),
    (
        "Objective 1: Improve the accuracy of daily production planning using data-driven demand fo",
        "Objective 1: Improve the accuracy of daily production planning using data-driven demand forecasting that learns from each "
        "business’s sales history and displays next-day recommended quantities in the business application.",
    ),
    (
        "Objective 2: Reduce food waste caused by overproduction. This objective focuses on minimiz",
        "Objective 2: Reduce food waste caused by overproduction by helping businesses align preparation with predicted demand and "
        "by facilitating discounted sales and donations before items are discarded.",
    ),
    (
        "Objective 4: Provide actionable surplus management options, including discounting and dona",
        "Objective 3: Provide actionable surplus management options, including discounting surplus for customers and donating "
        "unsold items to registered charity organizations through guided workflows.",
    ),
    (
        "Objective 5: Enable customer access to discounted surplus food through a user interface. T",
        "Objective 4: Enable customer access to discounted surplus food through a mobile interface with location-based discovery, "
        "shopping cart, and checkout for pickup or delivery.",
    ),
    (
        "Objective 6: Adapt predictions over time based on changing customer behavior and business ",
        "Objective 5: Adapt predictions over time as new daily sales data is collected, with confidence levels that reflect the "
        "amount of historical data available for each business.",
    ),
    (
        "Objective 7: Improve operational efficiency and reduce production-related costs. By aligni",
        "Objective 6: Improve operational efficiency and reduce production-related costs by providing dashboards and order management "
        "tools for business users.",
    ),
    (
        "Objective 8: Promote sustainable food business practices. This objective emphasizes enviro",
        "Objective 7: Promote sustainable food business practices by enabling structured charity donations and tracking surplus outcomes.",
    ),
    (
        "Stakeholders are individuals or entities that have an interest in, or are impacted by, the",
        "Stakeholders are individuals or entities that have an interest in, or are impacted by, the outcome of the project. They are "
        "the source of requirements and the primary users of the delivered system.",
    ),
    (
        "The key stakeholders for this system are listed in Table 2, along with their interests, im",
        "The key stakeholders for this system are listed in Table 2, along with their interests, importance, and role descriptions.",
    ),
    (
        "This section defines the scope and limitations of the proposed intelligent food waste redu",
        "This section defines the scope and limitations of the implemented Wasteless system. It clarifies intended functionality, "
        "target users, and operational boundaries.",
    ),
    (
        "The primary objective of this project is to develop an intelligent food waste reduction sy",
        "The scope covers design, implementation, and testing of a working mobile prototype with cloud data storage, scheduled "
        "analytics jobs, and machine learning-based demand recommendations.",
    ),
    (
        "It supports businesses offering multiple product categories and operating under varying da",
        "It supports businesses offering multiple product categories (e.g., bakery, restaurant, café) and operating under varying "
        "daily customer volumes, without requiring advanced technical expertise.",
    ),
    (
        "Each business is supported by its own adaptive prediction model that learns from historica",
        "Each business receives predictions derived from its own accumulated sales history. Forecast confidence improves as more "
        "daily records become available (typically from low to high confidence over several weeks of operation).",
    ),
    (
        "Based on predicted demand, the system provides recommended production quantities for each ",
        "Based on predicted demand, the system provides recommended production quantities for each catalog product, displayed to "
        "the business user each morning after automated processing.",
    ),
    (
        "The system automatically compares produced quantities with actual sales to identify surplu",
        "The system tracks produced and sold quantities on surplus listings and aggregates end-of-day results for forecasting and reporting.",
    ),
    (
        "The system includes a customer-facing application that allows users to view available surp",
        "The system includes a customer-facing application that allows users to view available surplus items, add them to a cart, "
        "and complete checkout with pickup or delivery options.",
    ),
    (
        "Any surplus food that remains unsold after being offered at a discount is automatically ma",
        "Surplus food may be listed directly for donation or flagged for automatic donation workflows when business rules are configured.",
    ),
    (
        "The system is designed to be user-friendly, scalable, and secure. It supports growth in th",
        "The system is designed to be user-friendly, scalable, and secure. Role-based access ensures businesses, customers, and "
        "charities interact only with appropriate data.",
    ),
    (
        "While the proposed system provides significant support for food waste reduction and production planning, several limitat",
        "While the system provides significant support for food waste reduction, several limitations apply to the current prototype:",
    ),
    (
        "The accuracy of demand predictions and production recommendations depends heavily on the quality, consistency, and compl",
        "Prediction accuracy depends on consistent recording of production and sales through daily surplus listings and completed orders.",
    ),
    (
        "The system does not explicitly account for sudden or unpredictable shifts in customer behavior, such as changes in prefe",
        "The system does not explicitly model sudden external shocks (e.g., road closures, unplanned closures) beyond calendar events "
        "stored for national or business-specific special days.",
    ),
    (
        "The system assumes that businesses have the capacity to produce items according to recommendations and sufficient storag",
        "The system assumes businesses can adjust production and storage practices to follow recommendations operationally.",
    ),
    (
        "The system requires regular interaction by business staff, including entering production and sales data, reviewing daily",
        "Business staff must publish surplus listings, manage orders, and review recommendations regularly for best results.",
    ),
    (
        "All data must be entered manually by the business, as the system is not designed for integration with other management o",
        "Operational data is entered through the mobile application; there is no direct integration with external point-of-sale systems "
        "in the current version.",
    ),
    (
        "The current version of the system does not integrate with point-of-sale systems, requiring all sales data to be entered ",
        "Sales quantities are updated when customer orders are fulfilled and when businesses complete order processing in the application.",
    ),
    (
        "The customer-facing component, which allows users to order discounted surplus items, may be limited by delivery areas, t",
        "Delivery is supported with a fixed service fee model; real-time logistics and driver assignment are outside the current scope.",
    ),
    # --- Chapter 2 ---
    (
        "This chapter outlines the functional and non-functional requirements of the proposed intelligent food waste reduction sy",
        "This chapter outlines the functional and non-functional requirements of the Wasteless system and analyzes how they were "
        "derived from business needs, stakeholder expectations, and the implemented prototype.",
    ),
    (
        "To design an effective food waste reduction system, multiple information-gathering methods were employed to ensure that ",
        "To design an effective food waste reduction system, multiple information-gathering methods were employed to ensure that "
        "requirements reflect real operational needs in the Jordanian food service context.",
    ),
    (
        "Interviews were conducted with owners, managers, and staff of bakeries, cafés, and small restaurants to gain first-hand ",
        "Interviews were conducted with owners, managers, and staff of bakeries, cafés, and small restaurants to understand production "
        "planning, surplus handling, and willingness to use a predictive mobile system with customer and charity interfaces.",
    ),
    (
        "On-site observation of food business operations provided valuable contextual information about daily workflows, producti",
        "On-site observation of food business operations provided contextual information about end-of-day discounting, donation calls "
        "to charities, and how staff adjust production informally.",
    ),
    (
        "Historical sales reports, production logs, and inventory records from participating businesses were examined to detect p",
        "Historical sales patterns and exported operational data were examined to inform forecasting features such as day of week, "
        "seasonal effects, and special calendar periods.",
    ),
    (
        "A comprehensive review of existing research, industry reports, and case studies was conducted to identify best practices",
        "A literature and market review of food waste platforms and demand forecasting approaches informed the choice of gradient-boosted "
        "regression for tabular sales history.",
    ),
    (
        "Functional requirements specify the key tasks the Wasteless system must perform, such as predictive demand forecasting, ",
        "Functional requirements specify the key tasks the Wasteless system must perform. The following requirements reflect the "
        "implemented prototype.",
    ),
    ("FR1 – Data Collection", "FR1 – User registration and profiles"),
    (
        "The system allows businesses to enter daily production and sales data for all products, including product attributes, ba",
        "The system allows businesses, customers, and charities to register securely, complete role-specific profile information, "
        "and sign in to access dedicated home screens. Businesses register location, hours, and business type; customers register "
        "contact and address details; charities register organization information.",
    ),
    ("FR2 – Business-Specific Demand Prediction", "FR2 – Product catalog management"),
    (
        "The system predicts daily product demand using a dedicated demand prediction model trained on the historical sales data ",
        "The system allows each business to maintain a reusable product catalog (menu templates) with names, categories, prices, "
        "and images, separate from daily surplus listings offered for sale or donation.",
    ),
    ("FR3 – Continuous Model Adaptation and Accuracy Improvement", "FR3 – Surplus listing and management"),
    (
        "The system continuously updates each business’s demand prediction model as new daily sales data is entered. This enables",
        "The system allows businesses to create daily surplus listings for sale or donation, specifying quantities, prices, discounts, "
        "expiry, and optional automatic donation rules for unsold items.",
    ),
    ("FR4 – Daily Recommendations", "FR4 – Demand prediction and daily recommendations"),
    (
        "The system provides production recommendations for all products. Recommendations are calculated from personalized predic",
        "The system generates next-day recommended production quantities per catalog product using machine learning trained on "
        "historical sales logs. Recommendations are refreshed automatically each morning and shown with a confidence indicator.",
    ),
    ("FR5 – Surplus Detection and Actions", "FR5 – Sales aggregation and analytics"),
    (
        "At the end of each day, the system detects surplus items by comparing production and actual sales. It then suggests acti",
        "At the end of each day, the system aggregates production and sales data into daily records used for forecasting and "
        "business dashboard analytics, including waste-related metrics.",
    ),
    ("FR6 – User Side for Discounts and Orders", "FR6 – Customer marketplace and checkout"),
    (
        "Customers can view discounted surplus products in the app and place orders for delivery or pickup. This feature creates ",
        "Customers can browse nearby businesses, view discounted surplus products, add items to a cart, and place orders for pickup "
        "or delivery with selected payment method (cash or card recorded in the application).",
    ),
    ("FR7 – Reporting and Analytics", "FR7 – Charity donation coordination"),
    (
        "The system generates daily and weekly reports summarizing production, sales, surplus, and waste. Visual dashboards and a",
        "Charities can browse available donations, add multiple items to a donation cart, submit coordinated requests, and track "
        "status through pickup completion. Businesses accept or reject requests and update pickup readiness.",
    ),
    ("FR8 – Notifications", "FR8 – Business order and dashboard features"),
    (
        "The system alerts businesses to significant deviations from predicted demand or potential surplus. Timely notifications ",
        "Businesses can view dashboards with sales-oriented charts, manage incoming customer orders through status workflow "
        "(pending, accepted, ready, completed), and review prediction results. Push notifications are planned for future releases.",
    ),
    (
        "Non-functional requirements define the quality attributes of the system, including usability, reliability, performance, ",
        "Non-functional requirements describe the qualities the system must uphold beyond its core features. "
        "The following paragraphs explain how Wasteless meets each of these expectations in practice.",
    ),
    (
        "The system supports businesses of varying sizes, from small cafés to larger outlets, and can handle increasing volumes o",
        "NFR1 – Scalability: Wasteless is built so that new businesses and users can join the platform without changing the "
        "mobile application. Each participant has a separate account and data space in the cloud, while all three user types "
        "share the same app with views tailored to their role. As more products, orders, and daily records are added, "
        "processing work that requires heavier computation is handled in the background on the server, keeping the app itself "
        "light and allowing the platform to grow with demand.",
    ),
    (
        "The system consistently provides accurate predictions and operates with minimal downtime, ensuring continuous support fo",
        "NFR2 – Reliability: The system is designed for dependable day-to-day use. Automated background tasks run on a fixed "
        "daily schedule to summarise sales activity and prepare the next day’s production recommendations before business hours "
        "begin. If a recommendation cannot be generated for a particular item, a simpler estimate based on recent sales is "
        "used instead. Orders, listings, and account information are stored continuously in the cloud, and analytical data "
        "is protected from accidental changes so forecasts remain trustworthy over time.",
    ),
    (
        "Production recommendations are generated quickly, ideally within minutes of receiving input data, allowing businesses to",
        "NFR3 – Performance: Production recommendations are prepared overnight so that business users receive them instantly "
        "when they open the app during the working day. Rather than waiting for calculations at the moment of use, the system "
        "reads results that were already computed and saved earlier. Everyday tasks such as managing the product catalog, "
        "publishing surplus offers, and handling customer orders involve only straightforward data access, which keeps "
        "screens responsive even when many users are active at the same time.",
    ),
    (
        "Sensitive business and customer data are protected through secure authentication, encryption, and role-based access cont",
        "NFR4 – Security: Each user signs in with a secure account and may access only the information and actions allowed "
        "for their role. A business owner cannot modify a customer’s profile, and a customer cannot alter another business’s "
        "listings. The system distinguishes between businesses, customers, and charities and applies appropriate permissions "
        "to each. Forecast and sales history used for planning are maintained by the system itself and cannot be edited "
        "directly through the app, which helps preserve the integrity of planning data.",
    ),
    (
        "The interface is intuitive and user-friendly for both business staff and customers. Visual dashboards, graphs, notificat",
        "NFR5 – Usability: Registration is broken into small, guided steps so that new users are not overwhelmed by a long "
        "form at once. Information entered in earlier steps is retained as the user progresses. After signing in, each role "
        "is taken directly to a home screen suited to their needs, with the most common actions—such as viewing the dashboard, "
        "listing surplus food, or browsing nearby offers—available within a few taps through clear navigation at the bottom "
        "of the screen.",
    ),
    (
        "The system continuously learns from daily sales data and adapts to changes in product demand, seasonal trends, and custo",
        "NFR6 – Adaptability: Forecast quality improves as the system collects more daily sales records for each business and "
        "product. Recommendations draw on recent history, typical weekly patterns, and special calendar periods such as "
        "holidays or Ramadan. The app indicates how much confidence can be placed in each suggestion, with stronger "
        "forecasts available once enough history has been gathered. As data accumulates over weeks and months, the system "
        "becomes better aligned with each business’s actual demand.",
    ),
    (
        "Updates to predictive models, adaptation factors, business parameters, and system features can be performed with minimal",
        "NFR7 – Maintainability: The application is organised into separate areas for screens, data structures, and supporting "
        "services, so that future changes can be made in one part of the system without affecting unrelated features. "
        "Background processing and forecasting logic are kept separate from the mobile interface. Written guides covering "
        "setup, system design, and day-to-day operations are provided so that new developers can understand how the platform "
        "works and extend it without studying the entire codebase from scratch.",
    ),
    (
        "By minimizing food waste and enabling donations or discounts for surplus products, the system promotes environmentally a",
        "NFR8 – Sustainability: Wasteless supports environmental goals by helping businesses sell or donate surplus food "
        "before it expires rather than discarding it. Businesses can offer reduced-price items to nearby customers or make "
        "donations available to charity organisations, who can request and collect multiple items in a single submission. "
        "By recommending more accurate production quantities and channelling leftover food to people who can use it, the "
        "platform reduces both overproduction at the source and disposal of edible surplus.",
    ),
    # --- Chapter 3 (intro paragraphs; figures unchanged in template) ---
    (
        "This chapter describes the design of the proposed intelligent food waste reduction system. It translates the system requ",
        "This chapter describes the design of the Wasteless system. It translates requirements into structured models showing how "
        "businesses, customers, charities, and automated backend processes interact.",
    ),
    (
        "It presents the overall system architecture, including the business-facing application, customer-facing application, and",
        "A single mobile application serves all roles, with navigation determined after login. Backend services handle secure data "
        "storage, image hosting, nightly sales aggregation, and morning demand forecasting.",
    ),
    (
        "Furthermore, this chapter explains key design decisions made to address practical constraints, such as the lack of point",
        "Key design decisions include separating the product catalog from daily surplus listings, using calendar dates aligned to "
        "the local time zone for nightly jobs, and coordinating charity donations through explicit status transitions.",
    ),
    (
        "This section presents the use case diagrams of the proposed system, illustrating how different actors interact with the ",
        "Use case diagrams (Figures 1–3) illustrate interactions for the business owner, customer, and charity organization respectively.",
    ),
    (
        "The business owner interacts with the system to plan production, monitor sales, and manage surplus food. After registeri",
        "The business owner registers, maintains the product catalog, publishes surplus for sale or donation, reviews predictions, "
        "manages customer orders, and processes charity donation requests.",
    ),
    (
        "Customers interact with the system by purchasing discounted surplus food items. After authentication, customers can view",
        "Customers register, allow location access, browse nearby businesses, view surplus offers, use the cart, and complete checkout.",
    ),
    (
        "Donation organizations use the system to collect surplus food in an organized and secure manner. Authorized organization",
        "Charities register, browse donation listings, build a multi-item donation cart, submit requests, and confirm pickup when food is ready.",
    ),
    (
        "This section presents the activity diagrams of the proposed system, illustrating the dynamic behavior and workflow of ke",
        "Activity diagrams (Figures 4–7) cover production recommendation generation, business surplus handling, customer purchase, "
        "and end-of-day feedback into forecasting data.",
    ),
    (
        "This section presents the sequence diagrams of the proposed system, showing message order between actors and Firestore/C",
        "Sequence diagrams (Figures 8–12) show interactions for daily recommendations, surplus detection and listing, discounted purchase, "
        "charity donation requests, and model refresh as new sales data arrives.",
    ),
    # --- Chapter 4 ---
    (
        "This chapter describes the implementation and testing of Wasteless as a Firebase-backed Flutter application.",
        "This chapter describes the implementation and testing of the Wasteless system, including data storage design, technology "
        "choices, core algorithms, and test cases.",
    ),
    (
        "The database schema is a document-oriented model in Cloud Firestore rather than relational tables.",
        "The system uses a cloud document database rather than a traditional relational schema. Figure 23 presents the logical "
        "relationship between major data collections.",
    ),
    (
        'The system revolves around the "FoodBusiness" entity, which represents restaurants, bakeries, or gro',
        "The system centers on the businesses collection, where each document represents a participating restaurant, bakery, or "
        "café. Businesses maintain reusable menu templates in the business_catalog_items collection; each catalog document "
        "includes a businessId field pointing to the owning business. This document-oriented layout supports tailored "
        "recommendations and product-level analytics without relational table joins.",
    ),
    (
        'Daily operations are recorded in the "ProductionRecord" and "SalesRecord" tables, capturing producti',
        "Daily operations are summarized in the sales_logs collection. Each document records production quantity, units sold, "
        "discount level, and waste-related metrics for one business, catalog product, and calendar date. These records are "
        "written by a scheduled end-of-day aggregation job from active surplus_items documents. When prepared quantity exceeds "
        "sales, surplus listings remain available for discounted sale or donation workflows.",
    ),
    (
        'Surplus management operates through two complementary pathways. The "Discount" table handles time-se',
        "Surplus management is modeled primarily in the surplus_items collection. Each document represents a live offer with "
        "listing type (sale or donation), pricing, discount percentage, quantities, status, and expiry. Coordinated charity "
        "pickups are tracked in the donations collection, optionally linked to a surplus listing via surplusItemId. Charities "
        "submit grouped requests in donation_requests so businesses can approve pickup while preserving an audit trail.",
    ),
    (
        "The system also monitors customer interactions closely. The \"Customer\" table registers app users, wh",
        "Customer activity is stored in the customers and orders collections. Profile documents hold contact and delivery "
        "location data. Order documents embed line items as an array, reference customerId and businessId, and record "
        "fulfillment method, payment method, and status. Completed sales contribute historical demand signals used to refine "
        "discounting and machine learning forecasts.",
    ),
    (
        "As illustrated in Figure 24, the schema integrates all these elements to support the system’s core f",
        "As illustrated in Figures 23 and 24, the data model supports production tracking, sales monitoring, surplus management, "
        "and customer interactions. Logical links between collections use document identifiers and reference fields (for example, "
        "businessId, customerId) rather than enforced foreign keys. Firestore security rules and application validation restrict "
        "each role to authorized reads and writes. The design supplies the historical data required for demand forecasting while "
        "supporting real-time mobile synchronization.",
    ),
    (
        "4.2 Tables Descriptions",
        "4.2 Firestore Collection Descriptions",
    ),
    (
        "This section provides a detailed description of the system’s database tables, outlining how each ent",
        "This section describes the main Firestore collections and their document fields, explaining how stored data supports "
        "production tracking, sales monitoring, surplus management, and customer interactions. Each collection groups related "
        "documents under a top-level path; references to other documents use string identifiers rather than relational foreign "
        "keys. Together, these stores form the foundation for operational analytics and machine learning-based demand forecasting.",
    ),
    (
        'As shown in Table 3, the "Food Business" table stores information about all participating businesses',
        "As shown in Table 3, the business profile store holds registration details, business type, operating hours, address with "
        "map coordinates, and optional logo for each participating business.",
    ),
    (
        'The "Product" table, illustrated in Table 4, captures details of each item offered',
        "Table 4 describes the business catalog store, which holds reusable menu templates (name, category, description, default price, image).",
    ),
    (
        'Table 5 shows the "Production Record" table, which logs daily production quantities',
        "Table 5 describes the daily sales log store, written by automated end-of-day aggregation. Each record summarizes production, "
        "sales, discount level, and waste-related metrics for one business, product, and date.",
    ),
    (
        'The "Sales Record" table, as illustrated in Table 6, records daily sales of each product',
        "Table 6 describes the surplus listing store for live sale and donation offers, including quantities, prices, discounts, status, and expiry.",
    ),
    (
        'The "Surplus Item" table, shown in Table 7, tracks unsold products',
        "Table 7 describes the donation store linking businesses and charities with pickup deadlines and workflow status.",
    ),
    (
        'As illustrated in Table 8, the "Discount" table manages temporary price reductions',
        "Table 8 describes the donation request store used by charities to submit and track bulk requests.",
    ),
    (
        'The "Donation" table, shown in Table 9, records surplus items donated to charities',
        "Table 9 describes the customer profile store for marketplace buyers.",
    ),
    (
        'Table 10 illustrates the "Customer" table, which stores information about users',
        "Table 10 describes the charity organization profile store.",
    ),
    (
        'The "Purchase" table, as shown in Table 11, captures transactions where customers buy',
        "Table 11 describes the customer order store, including line items, fulfillment method, fees, total, and order status.",
    ),
    (
        "This section provides an overview of the system’s architecture and the technologies used to implement it. It explains h",
        "This section describes the system architecture and technologies. The implementation uses a cross-platform mobile framework, "
        "managed cloud database and authentication, cloud file storage for images, and serverless scheduled jobs for analytics and forecasting.",
    ),
    (
        "The proposed system adopts a multi-tier architecture to separate responsibilities between user interaction, business logic, data storage, and machine learning-based demand forecasting. The system consists of the following layers:",
        "The system adopts a multi-tier architecture separating the mobile client, cloud data services, and machine learning processing:",
    ),
    (
        "Mobile Application Layer – Frontend and Backend",
        "Mobile Application Layer",
    ),
    (
        "Implemented entirely in Flutter (Dart), allowing both the frontend interface and backend business logic to be managed in a single framework.",
        "The user interface is implemented as a cross-platform mobile application. All three roles share one codebase with role-specific screens "
        "for registration, home navigation, settings, and core workflows.",
    ),
    (
        "Handles user interactions for businesses (e.g., recording production and sales, viewing recommendations) and customers (e.g., viewing discounted items and purchasing).",
        "Business users manage catalog and surplus items, review predictions and dashboards, and process orders and donations. Customers browse, "
        "cart, and checkout. Charities browse donations and submit cart requests.",
    ),
    (
        "Sends collected data to the database and communicates with the ML server via REST API.",
        "The application reads and writes operational data to the cloud database in real time. Demand forecasts are read from precomputed results "
        "stored in the database after scheduled morning processing.",
    ),
    (
        "Database Layer – MySQL",
        "Cloud Data Layer",
    ),
    (
        "Stores all persistent data required for system operations, including production and sales records, surplus items, discounts, donations, customers, and purchase records.",
        "Stores profiles, catalog items, surplus listings, orders, donations, donation requests, daily sales logs, special calendar days, and prediction results.",
    ),
    (
        "Ensures data consistency and integrity through proper primary and foreign key relationships.",
        "Security rules enforce role-based access so users can only modify authorized documents.",
    ),
    (
        "Allows the system to track historical data to improve forecasting accuracy over time.",
        "Historical sales logs enable the machine learning model to improve recommendations as data accumulates.",
    ),
    (
        "Machine Learning Layer – External Server",
        "Machine Learning Layer",
    ),
    (
        "The demand forecasting model runs on a separate machine learning server, independent of the main application.",
        "Demand forecasting uses gradient-boosted regression trained on historical sales data. Training is performed offline; "
        "inference runs in scheduled cloud jobs so mobile devices remain responsive.",
    ),
    (
        "Receives historical sales and production data through a REST API, performs predictive analysis, and returns daily production recommendations.",
        "Scheduled jobs read sales history and calendar factors, compute next-day demand per product, and store recommendations for display in the business app.",
    ),
    (
        "This separation ensures that computationally intensive forecasting tasks do not affect mob",
        "This separation keeps heavy computation off end-user devices and delivers ready-to-use recommendations each morning.",
    ),
    (
        "Table 12 illustrates the technologies used in each layer of the system architecture. The mobile application is developed using Flutter (Dart), handling both the frontend user interface and backend business logic for consistency and rapid development. Persistent data is managed by a MySQL database, storing information on sales, production, surplus items, discounts, donations, customers, and purchases. Demand forecasting and predictive analytics are performed on an external server using Python with scikit-learn and TensorFlow. Communication between the mobile application and the machine learning server is facilitated through a REST API using JSON, ensuring secure and structured data exchange.",
        "Table 12 summarizes the technologies used in each layer: the mobile client uses a cross-platform framework with state management and map services; "
        "persistent data and authentication use managed cloud services; images use cloud storage; scheduled jobs use serverless functions; "
        "model training uses Python with gradient-boosted regression libraries; inference uses the same model format deployed to the cloud jobs.",
    ),
    (
        "Mobile Application",
        "Mobile application (cross-platform)",
    ),
    (
        "Flutter (Dart)",
        "Flutter with Dart SDK",
    ),
    (
        "Both frontend UI and backend business logic implemented in Flutter for consistency and faster development",
        "Single codebase for Android and iOS with shared UI components and navigation",
    ),
    (
        "Database",
        "Cloud database and authentication",
    ),
    (
        "MySQL",
        "Firestore, Auth, Storage, Cloud Functions",
    ),
    (
        "Stores all persistent data including sales, production, surplus, discounts, donations, customers, and purchases",
        "Stores all operational documents and media URLs",
    ),
    (
        "Machine Learning",
        "Machine learning (train + scheduled inference)",
    ),
    (
        "Python (scikit-learn / TensorFlow)",
        "Python (XGBoost, pandas, scikit-learn) + Node.js serverless",
    ),
    (
        "External server that trains and runs the demand forecasting model",
        "Offline training; daily inference in cloud scheduler",
    ),
    (
        "Communication",
        "Client–cloud communication",
    ),
    (
        "REST API (JSON)",
        "Firebase SDK and Admin SDK",
    ),
    (
        "Enables secure and structured communication between the app and ML server",
        "Real-time listeners and secure writes per user role",
    ),
    (
        "Unified development: Using Flutter for both frontend and backend reduce complexity and development time.",
        "Unified mobile codebase for three roles reduces development and maintenance effort.",
    ),
    (
        "Scalability: Separation of ML server allows model updates without affecting mobile application performance.",
        "Scalability: Cloud services and serverless jobs scale with user growth; model files can be updated independently.",
    ),
    (
        "Data integrity: MySQL ensures reliable storage of all business and customer data.",
        "Data integrity: Server-only writes for sales logs and predictions protect analytical data.",
    ),
    (
        "Flexibility: REST API allows future integration with POS systems or additional services.",
        "Flexibility: Additional HTTP endpoints could be added later for POS or ERP integration.",
    ),
    (
        "Improved efficiency: Centralized business logic in Flutter and externalized forecasting provides faster app response and more accurate predictions.",
        "Improved efficiency: Precomputed forecasts provide fast business screens during peak hours.",
    ),
    (
        "The following section outlines the algorithms behind the system’s major functions, detailing how it analyzes historical data, predicts demand, manages surplus items, and supports informed production decisions.",
        "The following section outlines the algorithms behind major system functions in plain operational terms.",
    ),
    (
        "Algorithm 1: Recording Production Data",
        "Algorithm 1: Publishing surplus (production snapshot)",
    ),
    (
        "Each day, the business records the quantity of products produced. The system stores this information in the database along with the production date. This allows the system to track what items are available for sale and later detect any surplus.",
        "When a business creates a surplus listing, the system records the item name, planned quantity, pricing, discount, expiry, and whether the listing is for sale or donation. Optional links to catalog products keep naming consistent for forecasting.",
    ),
    (
        "The business enters the product and quantity produced for the day.",
        "The business selects a catalog product or enters item details and confirms quantities.",
    ),
    (
        "The system saves this information in the Production Records table.",
        "The listing is saved to the cloud database and appears in the business surplus hub and relevant customer or charity views.",
    ),
    (
        "Algorithm 2: Recording Sales Data",
        "Algorithm 2: Recording sales through orders",
    ),
    (
        "The system keeps track of the quantity of products sold to customers. This data is essential for detecting surplus items and improving future demand forecasts.",
        "When customers purchase surplus items, orders are created and inventory is reserved. When the business marks orders complete, sold quantities on surplus listings are updated.",
    ),
    (
        "At the end of the day (or in real time), the business records sales data for each product.",
        "Sales may occur throughout the day; end-of-day aggregation still runs to build training records.",
    ),
    (
        "The system saves the sales information in the Sales Records table.",
        "Updated quantities feed into nightly aggregation for the next forecasting cycle.",
    ),
    (
        "Algorithm 3: Detecting Surplus Items",
        "Algorithm 3: End-of-day sales aggregation",
    ),
    (
        "Surplus occurs when the quantity produced exceeds the quantity sold. The system identifies surplus items and marks them for discounting or donation.",
        "Each night a scheduled job summarizes the day’s production and sales per product, computes waste-related metrics, and writes one analytical record per business, product, and date.",
    ),
    (
        "For each product, the system calculates the difference between the quantity produced and the quantity sold.",
        "The job uses surplus listing fields and completed orders and donations for that calendar day.",
    ),
    (
        'If the quantity produced is greater than the quantity sold, the system creates a Surplus I',
        "These records become the historical basis for next-day demand prediction.",
    ),
    (
        'The surplus item is marked as “Pending Discount” and stored with the detection date.',
        "Unsold quantity remains visible on listings until sold, donated, or expired.",
    ),
    (
        "Algorithm 4: Requesting Daily Forecast",
        "Algorithm 4: Daily demand forecasting",
    ),
    (
        "To prevent overproduction, the system predicts daily demand using the latest trained machine learning model based on historical sales and production data. The model is retrained periodically (e.g., monthly or quarterly) to incorporate updated trends and patterns.",
        "Each morning a scheduled job loads recent sales history and calendar features (day of week, month, weekend, special days), applies the trained regression model, and stores recommended quantities per catalog product.",
    ),
    (
        "The system collects historical sales and production data for all products.",
        "History is grouped per business and product series.",
    ),
    (
        "The data is sent to the external machine learning server via the REST API.",
        "Inference runs in the cloud job using the deployed model artifact.",
    ),
    (
        "The ML server uses the most recently trained model to analyze the data and return predicte",
        "Results include recommended quantity, confidence level, and target date.",
    ),
    (
        "The predicted demand is saved in the system and used to generate daily production recommen",
        "Business users view recommendations on the Predictions screen after morning processing.",
    ),
    (
        "The ML model is retrained at predefined intervals (e.g., every 1–3 months) using updated h",
        "The model can be retrained offline when sufficient new data is available; a weekly job flags businesses ready for retraining.",
    ),
    (
        "Algorithm 5: Generating Daily Production Recommendations",
        "Algorithm 5: Presenting recommendations to the business",
    ),
    (
        "Based on the forecast, the system suggests how much of each product the business should pr",
        "The application displays recommended quantities alongside catalog names and confidence indicators.",
    ),
    (
        "Algorithm 6: Handling Discount Lifecycle",
        "Algorithm 6: Discounted sale listings",
    ),
    (
        "Unsold surplus items can be offered to customers at a discounted price through the app. The system manages the discount lifecycle.",
        "Businesses set a discount percentage on sale listings. Customers see reduced prices in the marketplace until items sell out or expire.",
    ),
    (
        "When a surplus item is detected, the system applies a discount and marks the item as “Discounted.”",
        "The business opens the Surplus Hub, selects a catalog product, and enters produced quantity, in-store sold quantity, discount percentage, and expiry date.",
    ),
    (
        "The discounted item is listed in the app for customers to purchase.",
        "The system computes surplus quantity for the app and discounted unit price from the catalog price, then saves a sale listing (listingType sale, status available) in the database.",
    ),
    (
        "The system monitors the item until the discount period ends.",
        "Customers browse nearby businesses and view sale listings with reduced prices while quantity remains and the expiry date has not passed.",
    ),
    (
        "If some items remain unsold after the discount period, the system marks them for donation.",
        "When customers place orders, stock is reserved and sold quantities are updated on completion; listings with no remaining quantity or past expiry are removed from the marketplace. Donation is a separate workflow (Algorithm 7), not an automatic step after discounting.",
    ),
    (
        "Algorithm 7: Processing Donations of Unsold Items",
        "Algorithm 7: Charity donation workflow",
    ),
    (
        "Items that remain unsold after the discount period are donated to reduce waste.",
        "Charities submit donation requests; businesses accept or reject, mark ready for pickup, and charities confirm completion.",
    ),
    (
        "The system creates a donation record for each unsold surplus item.",
        "The business publishes a donation listing (listingType donation) or responds to charity requests on existing donation offers.",
    ),
    (
        "The donation record includes the item, quantity, recipient, and donation date.",
        "Charities browse available donations, add items to a cart, and submit pickup requests with quantity and deadline.",
    ),
    (
        'The surplus item status is updated to “Donated” in the database.',
        "The business accepts or rejects requests, marks items ready for pickup, and both parties confirm completion; donation and surplus records are updated accordingly.",
    ),
    (
        "Algorithm 8: Customer Purchase via App",
        "Algorithm 8: Customer checkout",
    ),
    (
        "Customers can purchase discounted surplus items through the mobile application.",
        "Customers confirm cart contents, choose pickup or delivery, select payment method, and receive order confirmation.",
    ),
    (
        "The customer selects a discounted item and the quantity to purchase.",
        "The customer adds sale listings to the cart from a business detail screen and opens checkout.",
    ),
    (
        "The system checks if the requested quantity is available.",
        "The customer chooses pickup or delivery, enters or confirms an address when needed, and selects a payment method.",
    ),
    (
        "If available, a purchase record is created, and the item quantity is updated.",
        "The system creates an order and reserves quantity on each surplus listing referenced in the cart.",
    ),
    (
        'If all units are sold, the system marks the surplus item as “Sold.”',
        "The business accepts, prepares, and marks the order complete; sold quantities on surplus listings are updated.",
    ),
    (
        "The system confirms the purchase to the customer.",
        "The customer sees order confirmation and can track status until pickup or delivery is complete.",
    ),
    (
        "This section presents the test cases designed to validate both the functional and non-func",
        "This section presents functional and non-functional test cases used to validate the prototype.",
    ),
    (
        "The functional test cases focus on verifying the correct operation of the system’s core fe",
        "Functional tests verify registration, surplus listing, checkout, donations, predictions, and security rules.",
    ),
    (
        "Non-functional test cases assess the system’s overall quality and performance characterist",
        "Non-functional tests address performance, security, usability, and reliability.",
    ),
    # --- Chapter 5 ---
    (
        "The Intelligent Food Waste Reduction System provides a robust and comprehensive solution t",
        "Wasteless provides a practical solution for reducing food waste by combining demand forecasting, surplus marketplace features, "
        "and charity coordination in one mobile platform.",
    ),
    (
        "The system integrates several key functionalities to ensure effective waste reduction. Fir",
        "The system integrates catalog and surplus management, customer ordering with location-based discovery, charity donation carts, "
        "automated daily analytics, and machine learning recommendations.",
    ),
    (
        "The system also provides a customer-facing mobile application, allowing users to view and ",
        "Testing on Android devices confirmed core flows for all three roles.",
    ),
    (
        "From a technological perspective, the architecture combines Flutter for both frontend and ",
        "The architecture uses a cross-platform mobile client, managed cloud data services, scheduled analytics jobs, and gradient-boosted "
        "regression for demand forecasting—appropriate for small and medium food businesses without dedicated IT staff.",
    ),
    (
        "In conclusion, this project demonstrates that an intelligent, automated, and data-driven s",
        "In conclusion, this project demonstrates that an accessible, data-driven mobile system can support production planning, "
        "surplus redistribution, and sustainable practices for local food businesses.",
    ),
    (
        "While the current system successfully implements the core functions for food waste reducti",
        "While the current prototype successfully implements core waste-reduction functions, several enhancements are recommended:",
    ),
    (
        "Point-of-Sale (POS) Integration: Connecting the system with POS terminals would allow real",
        "Point-of-sale integration to import sales automatically and reduce manual data entry.",
    ),
    (
        "Advanced Machine Learning Models: Future enhancements could use deep learning or ensemble ",
        "Advanced models and automated retraining pipelines as national usage grows.",
    ),
    (
        "Multi-Business and Comparative Analytics: Expanding the system to multiple businesses woul",
        "Regional analytics dashboard for policymakers and partner organizations.",
    ),
    (
        "Enhanced Mobile App Features: Adding push notifications, loyalty programs, or real-time tr",
        "Push notifications for orders and donation status; loyalty rewards for frequent customers.",
    ),
    (
        "Comprehensive Waste Analytics Dashboard: A dashboard visualizing surplus, discount usage, ",
        "Expanded environmental impact reporting (meals saved, waste diverted).",
    ),
    (
        "Integration with Donation Platforms: Automating connections with charities or food donatio",
        "Partnerships with additional charity networks beyond in-app registration.",
    ),
    (
        "User Feedback Integration: Collecting feedback from both customers and businesses would gu",
        "In-app ratings and feedback on prediction usefulness per product.",
    ),
    (
        "In summary, these future improvements would not only enhance system functionality but also",
        "These improvements would strengthen Wasteless as a scalable tool for food waste reduction in Jordan and similar markets.",
    ),
]

LIST_OF_TABLES_CAPTIONS = {
    3: "Table 3: Business Profile Store",
    4: "Table 4: Product Catalog Store",
    5: "Table 5: Daily Sales Log Store",
    6: "Table 6: Surplus Listing Store",
    7: "Table 7: Donation Store",
    8: "Table 8: Donation Request Store",
    9: "Table 9: Customer Profile Store",
    10: "Table 10: Charity Profile Store",
    11: "Table 11: Customer Order Store",
}
