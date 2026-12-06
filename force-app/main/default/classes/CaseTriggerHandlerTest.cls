@isTest
private class CaseTriggerHandlerTest {

    private static Integer openCount(Id accId) {
        return [SELECT Open_Cases__c FROM Account WHERE Id = :accId].Open_Cases__c.intValue();
    }

    @isTest
    static void countsOpenCasesOnInsert() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;

        List<Case> cases = new List<Case>();
        for (Integer i = 0; i < 3; i++) {
            cases.add(new Case(AccountId = acc.Id, Subject = 'Test ' + i, Status = 'New', Origin = 'Email'));
        }

        Test.startTest();
        insert cases;
        Test.stopTest();

        Assert.areEqual(3, openCount(acc.Id), 'Three open cases expected');
    }

    @isTest
    static void closingCaseReducesCount() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        Case c1 = new Case(AccountId = acc.Id, Subject = 'A', Status = 'New', Origin = 'Email');
        Case c2 = new Case(AccountId = acc.Id, Subject = 'B', Status = 'New', Origin = 'Email');
        insert new List<Case>{ c1, c2 };

        Test.startTest();
        c1.Status = 'Closed';
        c1.Resolution_Notes__c = 'Fixed in test'; // required by our validation rule
        update c1;
        Test.stopTest();

        Assert.areEqual(1, openCount(acc.Id), 'One open case should remain');
    }

    @isTest
    static void deletingCaseReducesCount() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        Case c1 = new Case(AccountId = acc.Id, Subject = 'A', Status = 'New', Origin = 'Email');
        insert c1;

        Test.startTest();
        delete c1;
        Test.stopTest();

        Assert.areEqual(0, openCount(acc.Id), 'Count should go back to zero');
    }

    @isTest
    static void movingCaseUpdatesBothAccounts() {
        Account accA = new Account(Name = 'Account A');
        Account accB = new Account(Name = 'Account B');
        insert new List<Account>{ accA, accB };
        Case c1 = new Case(AccountId = accA.Id, Subject = 'Move me', Status = 'New', Origin = 'Email');
        insert c1;

        Test.startTest();
        c1.AccountId = accB.Id;
        update c1;
        Test.stopTest();

        Assert.areEqual(0, openCount(accA.Id), 'Old account should drop to zero');
        Assert.areEqual(1, openCount(accB.Id), 'New account should have one');
    }
}