public without sharing class CaseTriggerHandler {

    // Recalculates Open_Cases__c on every Account touched by these cases
    public static void updateOpenCaseCount(List<Case> newCases, Map<Id, Case> oldMap) {
        Set<Id> accountIds = new Set<Id>();
        Boolean isUpdate = (newCases != null && oldMap != null);

        // Insert, update, undelete: collect the current AccountId
        if (newCases != null) {
            for (Case c : newCases) {
                if (isUpdate) {
                    Case oldCase = oldMap.get(c.Id);
                    // Only recount if the account or open/closed state changed
                    if (c.AccountId == oldCase.AccountId && c.IsClosed == oldCase.IsClosed) {
                        continue;
                    }
                }
                if (c.AccountId != null) {
                    accountIds.add(c.AccountId);
                }
            }
        }

        // Update, delete: also collect the previous AccountId
        if (oldMap != null) {
            for (Case c : oldMap.values()) {
                if (c.AccountId != null) {
                    accountIds.add(c.AccountId);
                }
            }
        }

        if (accountIds.isEmpty()) {
            return;
        }

        // Start every account at 0, so accounts with no open cases get reset
        Map<Id, Integer> openCounts = new Map<Id, Integer>();
        for (Id accId : accountIds) {
            openCounts.put(accId, 0);
        }

        // One aggregate query for all accounts (bulk-safe, no SOQL in loops)
        for (AggregateResult ar : [
            SELECT AccountId accId, COUNT(Id) total
            FROM Case
            WHERE AccountId IN :accountIds AND IsClosed = false
            GROUP BY AccountId
        ]) {
            openCounts.put((Id) ar.get('accId'), (Integer) ar.get('total'));
        }

        List<Account> accountsToUpdate = new List<Account>();
        for (Id accId : openCounts.keySet()) {
            accountsToUpdate.add(new Account(Id = accId, Open_Cases__c = openCounts.get(accId)));
        }
        update accountsToUpdate;
    }
}