trigger CaseTrigger on Case (after insert, after update, after delete, after undelete) {
    CaseTriggerHandler.updateOpenCaseCount(Trigger.new, Trigger.oldMap);
}