/// Multi-Strategy CD. Allocation prototype only. No custody or external calls.
module anemone_v3::allocation;

use sui::package::{Self, UpgradeCap};

const E_CAP: u64 = 0;
const E_LENGTH: u64 = 1;
const E_ROUTE: u64 = 2;
const E_WEIGHT: u64 = 3;
const E_DUST: u64 = 4;
const E_MINIMUM: u64 = 5;
const BPS: u64 = 10000;
const MAX_LEGS: u64 = 8;

/// Each route ID identifies one strategy configuration, not a payee address.
public struct Policy has key {
    id: UID,
    routes: vector<address>,
    weights: vector<u64>,
    minimums: vector<u64>,
}

public fun seal(
    cap: UpgradeCap, routes: vector<address>, weights: vector<u64>,
    minimums: vector<u64>, ctx: &mut TxContext,
) {
    assert!(package::version(&cap) == 1 &&
        object::id_to_address(&package::upgrade_package(&cap)) ==
        std::type_name::original_id<Policy>(), E_CAP);
    validate(&routes, &weights, &minimums);
    package::make_immutable(cap);
    transfer::freeze_object(Policy { id: object::new(ctx), routes, weights, minimums });
}

fun validate(routes: &vector<address>, weights: &vector<u64>, mins: &vector<u64>) {
    let n = routes.length();
    assert!(n >= 2 && n <= MAX_LEGS && weights.length() == n && mins.length() == n, E_LENGTH);
    let mut i = 0;
    let mut sum = 0;
    while (i < n) {
        assert!(routes[i] != @0x0, E_ROUTE);
        let mut j = 0;
        while (j < i) {
            assert!(routes[j] != routes[i], E_ROUTE);
            j = j + 1;
        };
        assert!(weights[i] > 0 && weights[i] <= BPS, E_WEIGHT);
        assert!(mins[i] > 0, E_MINIMUM);
        sum = sum + weights[i];
        i = i + 1;
    };
    assert!(sum == BPS, E_WEIGHT);
}

/// The caller gets route IDs and amounts in the same frozen order.
public fun quote(policy: &Policy, principal: u64): (vector<address>, vector<u64>) {
    (policy.routes, split(principal, &policy.weights, &policy.minimums))
}

fun split(principal: u64, weights: &vector<u64>, mins: &vector<u64>): vector<u64> {
    let mut amounts = vector[];
    let mut left = principal;
    let mut largest = 0;
    let mut i = 0;
    while (i < weights.length()) {
        let amount = (((principal as u128) * (weights[i] as u128) / (BPS as u128)) as u64);
        amounts.push_back(amount);
        left = left - amount;
        if (weights[i] > weights[largest]) largest = i;
        i = i + 1;
    };
    let remainder = amounts.borrow_mut(largest);
    *remainder = *remainder + left;
    while (i > 0) {
        i = i - 1;
        assert!(amounts[i] >= mins[i], E_DUST);
    };
    amounts
}

#[test]
fun example() {
    validate(&vector[@0xa, @0xb], &vector[6000,4000], &vector[1,1]);
    assert!(split(100_000_000_000, &vector[6000,4000], &vector[1,1])
        == vector[60_000_000_000,40_000_000_000]);
}

#[test]
fun tie_and_dust() {
    assert!(split(101, &vector[5000,5000], &vector[1,1]) == vector[51,50]);
    assert!(split(101, &vector[3000,3000,4000], &vector[1,1,1]) == vector[30,30,41]);
}

#[test]
fun maximum() {
    let n = 18_446_744_073_709_551_615u64;
    let amounts = split(n, &vector[9000,1000], &vector[1,1]);
    assert!(amounts[0] + amounts[1] == n);
}

#[test, expected_failure(abort_code = E_WEIGHT)]
fun invalid_total() { validate(&vector[@0xa,@0xb], &vector[5000,4999], &vector[1,1]); }

#[test, expected_failure(abort_code = E_ROUTE)]
fun duplicate() { validate(&vector[@0xa,@0xa], &vector[5000,5000], &vector[1,1]); }

#[test, expected_failure(abort_code = E_DUST)]
fun below_minimum() { split(100, &vector[6000,4000], &vector[1,41]); }

#[test, expected_failure(abort_code = E_LENGTH)]
fun missing_route() { validate(&vector[@0xa], &vector[5000,5000], &vector[1,1]); }
