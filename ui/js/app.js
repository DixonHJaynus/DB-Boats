(() => {
    'use strict';

    const state = {
        open: false,
        locationKey: null,
        catalog: [],
        myBoats: [],
        currency: 2,
        maxBoats: 5,
        tab: 'buy',
    };

    const $ = (id) => document.getElementById(id);
    const app = $('app');
    const content = $('content');
    const modal = $('modal');

    const resourceName = () => (typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'DB-Boats');

    const post = (name, data = {}) => {
        fetch(`https://${resourceName()}/${name}`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json; charset=UTF-8' },
            body: JSON.stringify(data),
        }).catch(() => {});
    };

    const money = (n) => '$' + Number(n || 0).toLocaleString('en-US', { minimumFractionDigits: 2, maximumFractionDigits: 2 });

    const el = (tag, cls, text) => {
        const node = document.createElement(tag);
        if (cls) node.className = cls;
        if (text != null) node.textContent = text;
        return node;
    };

    const priceText = (boat) => {
        if (state.currency === 0) return money(boat.cash);
        if (state.currency === 1) return boat.gold + ' gold';
        return money(boat.cash) + '  /  ' + boat.gold + ' gold';
    };

    function closeModal() {
        modal.classList.add('hidden');
        modal.innerHTML = '';
    }

    function hide() {
        app.classList.add('hidden');
        closeModal();
        state.open = false;
    }

    function render() {
        $('boat-count').textContent = '(' + state.myBoats.length + '/' + state.maxBoats + ')';
        document.querySelectorAll('.tab').forEach((t) => {
            t.classList.toggle('active', t.dataset.tab === state.tab);
        });
        content.innerHTML = '';
        if (state.tab === 'buy') {
            renderBuy();
        } else {
            renderMy();
        }
    }

    function renderBuy() {
        if (!state.catalog.length) {
            content.appendChild(el('div', 'empty', 'No vessels listed at this dock.'));
            return;
        }
        const categories = {};
        state.catalog.forEach((boat) => {
            (categories[boat.category] = categories[boat.category] || []).push(boat);
        });
        let itemNo = 0;
        Object.keys(categories).forEach((category) => {
            content.appendChild(el('div', 'category', category));
            categories[category].forEach((boat) => {
                itemNo += 1;
                const row = el('div', 'row');
                row.appendChild(el('div', 'row-no', 'No. ' + itemNo));
                const info = el('div', 'row-info');
                info.appendChild(el('div', 'row-title', boat.label));
                info.appendChild(el('div', 'row-sub price-line', priceText(boat)));
                info.addEventListener('click', () => post('preview', { model: boat.model }));
                row.appendChild(info);
                const buy = el('button', 'btn btn-gold', 'Purchase');
                buy.addEventListener('click', () => openBuyModal(boat));
                row.appendChild(buy);
                content.appendChild(row);
            });
        });
    }

    function renderMy() {
        if (!state.myBoats.length) {
            content.appendChild(el('div', 'empty', 'You own no vessels.'));
            return;
        }
        state.myBoats.forEach((boat) => {
            const row = el('div', 'row');
            const info = el('div', 'row-info');
            info.appendChild(el('div', 'row-title', boat.name));
            const status = boat.stored ? 'Parked' : 'On the water';
            const sub = el('div', 'row-sub', boat.label + '  ·  ' + status);
            sub.classList.add(boat.stored ? 'status-stored' : 'status-out');
            info.appendChild(sub);
            row.appendChild(info);

            const actions = el('div', 'row-actions');
            if (boat.stored) {
                const launch = el('button', 'btn', 'Launch');
                launch.addEventListener('click', () => post('retrieve', { boatId: boat.id }));
                actions.appendChild(launch);
            }
            const sell = el('button', 'btn btn-danger', 'Sell ' + money(boat.sellPrice));
            sell.addEventListener('click', () => openSellModal(boat));
            actions.appendChild(sell);
            row.appendChild(actions);
            content.appendChild(row);
        });
    }

    function openBuyModal(boat) {
        closeModal();
        const box = el('div', 'modal-box');
        box.appendChild(el('h2', 'modal-title', 'Order Form'));
        box.appendChild(el('div', 'modal-item', boat.label));
        box.appendChild(el('label', 'modal-label', 'Name of Vessel'));

        const input = document.createElement('input');
        input.type = 'text';
        input.maxLength = 30;
        input.value = boat.label;
        box.appendChild(input);

        let useCash = state.currency !== 1;
        if (state.currency === 2) {
            const choice = el('div', 'currency-choice');
            const cashBtn = el('button', 'btn currency-btn active', 'Cash ' + money(boat.cash));
            const goldBtn = el('button', 'btn currency-btn', 'Gold ' + boat.gold);
            cashBtn.addEventListener('click', () => {
                useCash = true;
                cashBtn.classList.add('active');
                goldBtn.classList.remove('active');
            });
            goldBtn.addEventListener('click', () => {
                useCash = false;
                goldBtn.classList.add('active');
                cashBtn.classList.remove('active');
            });
            choice.appendChild(cashBtn);
            choice.appendChild(goldBtn);
            box.appendChild(choice);
        } else {
            box.appendChild(el('div', 'modal-price', 'Price Current: ' + priceText(boat)));
        }

        const buttons = el('div', 'modal-buttons');
        const cancel = el('button', 'btn', 'Cancel');
        cancel.addEventListener('click', closeModal);
        const confirm = el('button', 'btn btn-gold', 'Place Order');
        const submit = () => {
            const name = input.value.trim() || boat.label;
            closeModal();
            post('buy', { model: boat.model, name: name, useCash: useCash });
        };
        confirm.addEventListener('click', submit);
        input.addEventListener('keydown', (e) => {
            if (e.key === 'Enter') submit();
        });
        buttons.appendChild(cancel);
        buttons.appendChild(confirm);
        box.appendChild(buttons);

        modal.appendChild(box);
        modal.classList.remove('hidden');
        input.focus();
        input.select();
    }

    function openSellModal(boat) {
        closeModal();
        const box = el('div', 'modal-box');
        box.appendChild(el('h2', 'modal-title', 'Sell ' + boat.name + '?'));
        box.appendChild(el('div', 'modal-price', 'You will receive ' + money(boat.sellPrice) + ' for this ' + boat.label + '.'));
        box.appendChild(el('div', 'row-sub', 'Any cargo stored aboard will be lost.'));
        if (!boat.stored) {
            box.appendChild(el('div', 'row-sub', 'This boat is currently out on the water and will be removed.'));
        }
        const buttons = el('div', 'modal-buttons');
        const cancel = el('button', 'btn', 'Cancel');
        cancel.addEventListener('click', closeModal);
        const confirm = el('button', 'btn btn-danger', 'Confirm Sale');
        confirm.addEventListener('click', () => {
            closeModal();
            post('sell', { boatId: boat.id });
        });
        buttons.appendChild(cancel);
        buttons.appendChild(confirm);
        box.appendChild(buttons);
        modal.appendChild(box);
        modal.classList.remove('hidden');
    }

    window.addEventListener('message', (event) => {
        const data = event.data || {};
        if (data.action === 'open') {
            state.open = true;
            state.locationKey = data.locationKey;
            state.catalog = data.catalog || [];
            state.myBoats = data.myBoats || [];
            state.currency = data.currency;
            state.maxBoats = data.maxBoats || 5;
            state.tab = 'buy';
            $('loc-name').textContent = data.locationName || '';
            $('loc-type').textContent = 'Purveyors of Fine Watercraft · Est. 1880';
            render();
            app.classList.remove('hidden');
        } else if (data.action === 'close') {
            hide();
        } else if (data.action === 'refresh') {
            state.myBoats = data.myBoats || [];
            if (state.open) render();
        }
    });

    document.addEventListener('keydown', (e) => {
        if (e.key === 'Escape' && state.open) {
            if (!modal.classList.contains('hidden')) {
                closeModal();
            } else {
                post('close');
            }
        }
    });

    $('close-btn').addEventListener('click', () => post('close'));
    $('rotate-left').addEventListener('click', () => post('rotate', { dir: 'left' }));
    $('rotate-right').addEventListener('click', () => post('rotate', { dir: 'right' }));

    document.querySelectorAll('.tab').forEach((tab) => {
        tab.addEventListener('click', () => {
            state.tab = tab.dataset.tab;
            render();
        });
    });
})();