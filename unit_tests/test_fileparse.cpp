#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include "DataStructs.h"
#include "FileParser.h"

#include <vector>

TEST_CASE("getCustomerData") {
    std::vector<Customer> customers = getCustomerData();

    // Verify the file was found and parsed at least one record
    REQUIRE_FALSE(customers.empty());

    //Checks to ensure length of record is same as testing sample data
    CHECK(customers.size() == 10);

    // Verifies customer records are read correctly/have valid fields
    SECTION("Customer record has valid fields"){
        for (const auto& customer : customers){
            CHECK(customer.id > 0);
            CHECK_FALSE(customer.name.empty());
        }
    }

    //Checks against hardcoded sample data (hardcoded CSV)
    SECTION("First customer matches expected data"){
        CHECK(customers[0].id == 1);
        CHECK(customers[0].name == "Allison Hill");
    }
}

TEST_CASE("getOrderData reads existing OrderData.csv", "[FileParser][Order]") {
    std::vector<Order> orders = getOrderData();

    // Verify the file was found and parsed at least one record
    REQUIRE_FALSE(orders.empty());

    //Checks to ensure length of record is same as testing sample data
    CHECK(orders.size() == 10);

    // Verifies order records are read correctly/have valid fields
    SECTION("Order records have valid fields") {
        for (const auto& order : orders) {
            CHECK(order.order_id > 0);
            CHECK(order.customer_id > 0);
            CHECK(order.amount >= 0.0);
        }
    }

    //Checks against hardcoded sample data (hardcoded CSV)
    SECTION("First order matches expected data") {
        CHECK(orders[0].order_id == 1);
        CHECK(orders[0].customer_id == 9);
        CHECK_THAT(orders[0].amount, Catch::Matchers::WithinRel(47.43, 0.001));
    }
}
