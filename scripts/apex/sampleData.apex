// TechAssist Support - sample data for reports and dashboard
// Run with: SFDX: Execute Anonymous Apex with Editor Contents
//       or: sf apex run --file scripts/apex/sampleData.apex --target-org <alias>
Id techRt = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Technical_Support').getRecordTypeId();
Id billRt = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Billing_Support').getRecordTypeId();

List<Account> accounts = new List<Account>{
    new Account(Name = 'Globex Corp'),
    new Account(Name = 'Initech'),
    new Account(Name = 'Umbrella Health')
};
insert accounts;

List<String> priorities = new List<String>{ 'High', 'Medium', 'Low' };
List<String> origins    = new List<String>{ 'Email', 'Web', 'Phone' };
List<String> techCats   = new List<String>{ 'Technical', 'Account Access', 'General' };
List<String> billCats   = new List<String>{ 'Billing', 'General' };

List<String> techSubjects = new List<String>{
    'Login page not loading', 'Password reset email not received', 'App crashes on export',
    'Two-factor code not accepted', 'Dashboard shows blank charts', 'API returns 500 error',
    'Slow performance on reports', 'Cannot upload attachments'
};
List<String> billSubjects = new List<String>{
    'Charged twice this month', 'Refund not received', 'Invoice shows wrong VAT',
    'Need copy of last invoice', 'Card payment declined', 'Question about plan pricing'
};

List<Case> cases = new List<Case>();
for (Integer i = 0; i < techSubjects.size(); i++) {
    cases.add(new Case(
        RecordTypeId = techRt, Subject = techSubjects[i], Status = 'New',
        Category__c = techCats[Math.mod(i, techCats.size())],
        Priority = priorities[Math.mod(i, 3)], Origin = origins[Math.mod(i, 3)],
        AccountId = accounts[Math.mod(i, accounts.size())].Id
    ));
}
for (Integer i = 0; i < billSubjects.size(); i++) {
    cases.add(new Case(
        RecordTypeId = billRt, Subject = billSubjects[i], Status = 'New',
        Category__c = billCats[Math.mod(i, billCats.size())],
        Priority = priorities[Math.mod(i + 1, 3)], Origin = origins[Math.mod(i + 1, 3)],
        AccountId = accounts[Math.mod(i + 1, accounts.size())].Id
    ));
}

// Run the active case assignment rule so cases go to the right queue
Database.DMLOptions dmo = new Database.DMLOptions();
dmo.assignmentRuleHeader.useDefaultRule = true;
for (Case c : cases) {
    c.setOptions(dmo);
}
insert cases;

// Move some cases along the lifecycle
Map<Id, Case> updates = new Map<Id, Case>();
for (Integer i : new List<Integer>{ 0, 3, 8, 11 }) {           // closed
    updates.put(cases[i].Id, new Case(Id = cases[i].Id, Status = 'Closed',
        Resolution_Notes__c = 'Resolved during sample data setup.'));
}
for (Integer i : new List<Integer>{ 2, 6, 9 }) {               // in progress
    updates.put(cases[i].Id, new Case(Id = cases[i].Id, Status = 'Working'));
}
updates.put(cases[12].Id, new Case(Id = cases[12].Id, Status = 'Waiting on Customer'));
for (Integer i : new List<Integer>{ 1, 4 }) {                  // overdue examples
    updates.put(cases[i].Id, new Case(Id = cases[i].Id, SLA_Breached__c = true, IsEscalated = true));
}
update updates.values();

System.debug('Created ' + accounts.size() + ' accounts and ' + cases.size() + ' cases.');
