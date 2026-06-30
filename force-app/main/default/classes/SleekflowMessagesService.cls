public with sharing class SleekflowMessagesService {
    @TestVisible private static final String NAMED_CREDENTIAL = 'callout:SleekFlow_API';
    @TestVisible private static final Integer MESSAGE_LIMIT = 20;

    public class IntegrationException extends Exception {}

    public class SleekflowResponse {
        @AuraEnabled public ContactInfo contactInfo;
        @AuraEnabled public String conversationId;
        @AuraEnabled public String conversationUrl;
        @AuraEnabled public List<MessageInfo> messages;
    }

    public class ContactInfo {
        @AuraEnabled public String contactOwnerName;
        @AuraEnabled public String lastContactedFromCompany;
        @AuraEnabled public String lastContactedFromUser;
        @AuraEnabled public List<String> labels;
    }

    public class MessageInfo {
        @AuraEnabled public String fromName;
        @AuraEnabled public String messageContent;
        @AuraEnabled public String status;
        @AuraEnabled public Boolean isSentFromSleekflow;
    }

    public static SleekflowResponse getMessagesForPhone(String phoneNumber) {
        if (String.isBlank(phoneNumber)) {
            throw new IntegrationException('No phone number found on this record.');
        }

        Map<String, Object> contact = fetchContact(phoneNumber);
        Map<String, Object> conversation = fetchConversation(phoneNumber);

        String conversationId = getString(conversation, 'conversationId');
        List<MessageInfo> messages = new List<MessageInfo>();
        if (!String.isBlank(conversationId)) {
            messages = fetchMessages(conversationId);
        }

        SleekflowResponse response = new SleekflowResponse();
        response.contactInfo = toContactInfo(contact);
        response.conversationId = conversationId;
        response.conversationUrl = String.isBlank(conversationId)
            ? null
            : 'https://app.sleekflow.io/en/inbox?conversationId=' + EncodingUtil.urlEncode(conversationId, 'UTF-8');
        response.messages = messages;
        return response;
    }

    @TestVisible
    private static List<String> phoneVariants(String rawPhoneNumber) {
        Set<String> seen = new Set<String>();
        List<String> variants = new List<String>();
        addVariant(variants, seen, rawPhoneNumber);

        String digits = rawPhoneNumber == null ? '' : rawPhoneNumber.replaceAll('\\D', '');
        addVariant(variants, seen, digits);
        if (!String.isBlank(digits)) {
            addVariant(variants, seen, '+' + digits);
        }
        return variants;
    }

    private static void addVariant(List<String> variants, Set<String> seen, String value) {
        if (!String.isBlank(value) && !seen.contains(value)) {
            seen.add(value);
            variants.add(value);
        }
    }

    private static Map<String, Object> fetchContact(String phoneNumber) {
        for (String variant : phoneVariants(phoneNumber)) {
            HttpResponse response = sendGet('/contact?limit=1&offset=0&phoneNumber=' + encode(variant));
            if (response.getStatusCode() < 200 || response.getStatusCode() > 299) {
                continue;
            }

            Map<String, Object> contact = firstObject(response.getBody());
            if (contact != null) {
                return contact;
            }
        }
        return null;
    }

    private static Map<String, Object> fetchConversation(String phoneNumber) {
        for (String variant : phoneVariants(phoneNumber)) {
            HttpResponse response = sendGet('/conversation/all?limit=1&offset=0&phoneNumber=' + encode(variant));
            if (response.getStatusCode() < 200 || response.getStatusCode() > 299) {
                throw new IntegrationException('SleekFlow conversations API error: ' + response.getStatusCode());
            }

            Map<String, Object> conversation = firstObject(response.getBody());
            if (conversation != null) {
                return conversation;
            }
        }
        return null;
    }

    private static List<MessageInfo> fetchMessages(String conversationId) {
        HttpResponse response = sendGet('/conversation/message/' + encodePathSegment(conversationId) + '?limit=' + MESSAGE_LIMIT);
        if (response.getStatusCode() < 200 || response.getStatusCode() > 299) {
            throw new IntegrationException('SleekFlow messages API error: ' + response.getStatusCode());
        }

        List<MessageInfo> messages = new List<MessageInfo>();
        Object raw = JSON.deserializeUntyped(response.getBody());
        if (!(raw instanceof List<Object>)) {
            return messages;
        }

        for (Object item : (List<Object>) raw) {
            if (!(item instanceof Map<String, Object>)) {
                continue;
            }

            Map<String, Object> message = (Map<String, Object>) item;
            MessageInfo dto = new MessageInfo();
            dto.fromName = getString(message, 'from');
            dto.messageContent = getString(message, 'messageContent');
            dto.status = getString(message, 'status');
            dto.isSentFromSleekflow = getBoolean(message, 'isSentFromSleekflow');
            messages.add(dto);
        }
        return messages;
    }

    private static HttpResponse sendGet(String pathAndQuery) {
        HttpRequest request = new HttpRequest();
        request.setMethod('GET');
        request.setEndpoint(NAMED_CREDENTIAL + pathAndQuery);
        request.setHeader('Accept', 'application/json');
        request.setHeader('X-Sleekflow-Api-Key', '{!$Credential.Password}');
        request.setTimeout(120000);
        return new Http().send(request);
    }

    private static ContactInfo toContactInfo(Map<String, Object> contact) {
        if (contact == null) {
            return null;
        }

        ContactInfo info = new ContactInfo();
        info.contactOwnerName = pickString(contact, new List<String>{ 'ContactOwnerName', 'contactOwnerName', 'ownerName' });
        info.lastContactedFromCompany = pickString(contact, new List<String>{ 'LastContactedFromCompany', 'lastContactedFromCompany' });
        info.lastContactedFromUser = pickString(contact, new List<String>{ 'LastContactedFromUser', 'lastContactedFromUser' });
        info.labels = parseLabels(pickValue(contact, new List<String>{ 'Labels', 'labels' }));
        return info;
    }

    private static Map<String, Object> firstObject(String responseBody) {
        Object raw = JSON.deserializeUntyped(responseBody);
        if (!(raw instanceof List<Object>)) {
            return null;
        }

        List<Object> items = (List<Object>) raw;
        if (items.isEmpty() || !(items[0] instanceof Map<String, Object>)) {
            return null;
        }
        return (Map<String, Object>) items[0];
    }

    private static List<String> parseLabels(Object rawLabels) {
        List<String> labels = new List<String>();
        if (rawLabels == null) {
            return labels;
        }

        if (rawLabels instanceof List<Object>) {
            for (Object rawLabel : (List<Object>) rawLabels) {
                String label = null;
                if (rawLabel instanceof Map<String, Object>) {
                    Map<String, Object> labelMap = (Map<String, Object>) rawLabel;
                    label = pickString(labelMap, new List<String>{ 'name', 'label' });
                } else {
                    label = String.valueOf(rawLabel);
                }
                if (!String.isBlank(label)) {
                    labels.add(label);
                }
            }
            return labels;
        }

        if (rawLabels instanceof String) {
            for (String label : ((String) rawLabels).split(',')) {
                if (!String.isBlank(label)) {
                    labels.add(label.trim());
                }
            }
        }
        return labels;
    }

    private static Object pickValue(Map<String, Object> source, List<String> keys) {
        if (source == null) {
            return null;
        }

        for (String key : keys) {
            if (source.containsKey(key) && source.get(key) != null && String.valueOf(source.get(key)) != '') {
                return source.get(key);
            }
        }
        return null;
    }

    private static String pickString(Map<String, Object> source, List<String> keys) {
        Object value = pickValue(source, keys);
        return value == null ? null : String.valueOf(value);
    }

    private static String getString(Map<String, Object> source, String key) {
        if (source == null || !source.containsKey(key) || source.get(key) == null) {
            return null;
        }
        return String.valueOf(source.get(key));
    }

    private static Boolean getBoolean(Map<String, Object> source, String key) {
        if (source == null || !source.containsKey(key) || source.get(key) == null) {
            return false;
        }

        Object value = source.get(key);
        if (value instanceof Boolean) {
            return (Boolean) value;
        }
        return 'true'.equalsIgnoreCase(String.valueOf(value));
    }

    private static String encode(String value) {
        return EncodingUtil.urlEncode(value, 'UTF-8');
    }

    private static String encodePathSegment(String value) {
        return EncodingUtil.urlEncode(value, 'UTF-8').replace('+', '%20');
    }
}
