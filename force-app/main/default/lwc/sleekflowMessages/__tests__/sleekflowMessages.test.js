import { createElement } from 'lwc';
import SleekflowMessages from 'c/sleekflowMessages';
import getSleekflowMessages from '@salesforce/apex/SleekflowMessagesController.getSleekflowMessages';

jest.mock(
    '@salesforce/apex/SleekflowMessagesController.getSleekflowMessages',
    () => ({
        default: jest.fn()
    }),
    { virtual: true }
);

const SUCCESS_RESPONSE = {
    contactInfo: {
        contactOwnerName: 'Alex Lee',
        lastContactedFromCompany: '2026-06-08T10:30:00Z',
        lastContactedFromUser: '2026-06-09T11:45:00Z',
        labels: ['VIP', 'Warm Lead']
    },
    conversationId: 'conv-1',
    conversationUrl: 'https://app.sleekflow.io/en/inbox?conversationId=conv-1',
    messages: [
        {
            fromName: 'Customer',
            messageContent: 'Hello',
            status: 'Received',
            isSentFromSleekflow: false
        }
    ]
};

const flushPromises = () => new Promise((resolve) => setTimeout(resolve, 0));

describe('c-sleekflow-messages', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
    });

    it('shows a loading state while Apex resolves', async () => {
        getSleekflowMessages.mockReturnValue(new Promise(() => {}));

        const element = createComponent();

        expect(getSleekflowMessages).toHaveBeenCalledWith({
            recordId: '003000000000001AAA',
            objectApiName: 'Contact'
        });
        expect(element.shadowRoot.querySelector('lightning-spinner')).not.toBeNull();
    });

    it('renders contact metadata, labels, link, and messages', async () => {
        getSleekflowMessages.mockResolvedValue(SUCCESS_RESPONSE);

        const element = createComponent();
        await flushPromises();

        expect(element.shadowRoot.textContent).toContain('Alex Lee');
        expect(element.shadowRoot.textContent).toContain('SleekFlow Conversation (1 messages)');
        expect(element.shadowRoot.textContent).toContain('Customer');
        expect(element.shadowRoot.textContent).toContain('Hello');
        expect(element.shadowRoot.querySelectorAll('lightning-badge')).toHaveLength(3);

        const link = element.shadowRoot.querySelector('lightning-formatted-url');
        expect(link.value).toBe(SUCCESS_RESPONSE.conversationUrl);
        expect(link.label).toBe('Conversation Link');
    });

    it('renders the no-message empty state', async () => {
        getSleekflowMessages.mockResolvedValue({
            contactInfo: null,
            conversationId: null,
            conversationUrl: null,
            messages: []
        });

        const element = createComponent();
        await flushPromises();

        expect(element.shadowRoot.textContent).toContain('No SleekFlow messages found for this record.');
    });

    it('renders a friendly Apex error', async () => {
        getSleekflowMessages.mockRejectedValue({
            body: {
                message: 'Unable to load SleekFlow messages. Reference: SF-123'
            }
        });

        const element = createComponent();
        await flushPromises();

        expect(element.shadowRoot.textContent).toContain('Unable to load SleekFlow messages. Reference: SF-123');
        expect(element.shadowRoot.querySelector('[role="alert"]')).not.toBeNull();
    });

    it('refreshes messages when the refresh button is clicked', async () => {
        getSleekflowMessages.mockResolvedValue(SUCCESS_RESPONSE);

        const element = createComponent();
        await flushPromises();

        element.shadowRoot.querySelector('lightning-button-icon').click();
        await flushPromises();

        expect(getSleekflowMessages).toHaveBeenCalledTimes(2);
    });
});

function createComponent() {
    const element = createElement('c-sleekflow-messages', {
        is: SleekflowMessages
    });
    element.recordId = '003000000000001AAA';
    element.objectApiName = 'Contact';
    document.body.appendChild(element);
    return element;
}
