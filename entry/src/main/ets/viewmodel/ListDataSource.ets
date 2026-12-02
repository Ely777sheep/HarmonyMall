import { GoodsItem } from '../model/MallModels';

export abstract class BasicDataSource<T> implements IDataSource {
  private listeners: DataChangeListener[] = [];

  public abstract totalCount(): number;

  public abstract getData(index: number): T;

  public registerDataChangeListener(listener: DataChangeListener): void {
    if (this.listeners.indexOf(listener) < 0) {
      this.listeners.push(listener);
    }
  }

  public unregisterDataChangeListener(listener: DataChangeListener): void {
    const pos: number = this.listeners.indexOf(listener);
    if (pos >= 0) {
      this.listeners.splice(pos, 1);
    }
  }

  public notifyDataReload(): void {
    for (let i: number = 0; i < this.listeners.length; i++) {
      this.listeners[i].onDataReloaded();
    }
  }

  public notifyDataAdd(index: number): void {
    for (let i: number = 0; i < this.listeners.length; i++) {
      this.listeners[i].onDataAdd(index);
    }
  }

  public notifyDataChange(index: number): void {
    for (let i: number = 0; i < this.listeners.length; i++) {
      this.listeners[i].onDataChange(index);
    }
  }

  public notifyDataDelete(index: number): void {
    for (let i: number = 0; i < this.listeners.length; i++) {
      this.listeners[i].onDataDelete(index);
    }
  }

  public notifyDataMove(from: number, to: number): void {
    for (let i: number = 0; i < this.listeners.length; i++) {
      this.listeners[i].onDataMove(from, to);
    }
  }
}

export class ListDataSource extends BasicDataSource<GoodsItem> {
  private dataArray: GoodsItem[] = [];

  constructor(initialItems?: GoodsItem[]) {
    super();
    if (initialItems !== undefined) {
      this.dataArray = initialItems.slice();
    }
  }

  public totalCount(): number {
    return this.dataArray.length;
  }

  public getData(index: number): GoodsItem {
    if (index >= 0 && index < this.dataArray.length) {
      return this.dataArray[index];
    }
    return new GoodsItem();
  }

  public getAllData(): GoodsItem[] {
    return this.dataArray.slice();
  }

  public reloadData(items: GoodsItem[]): void {
    this.dataArray = items.slice();
    this.notifyDataReload();
  }

  public pushData(items: GoodsItem[]): void {
    for (let i: number = 0; i < items.length; i++) {
      this.dataArray.push(items[i]);
      this.notifyDataAdd(this.dataArray.length - 1);
    }
  }

  public addData(index: number, data: GoodsItem): void {
    const safeIndex: number = Math.max(0, Math.min(index, this.dataArray.length));
    this.dataArray.splice(safeIndex, 0, data);
    this.notifyDataAdd(safeIndex);
  }

  public updateItem(index: number, data: GoodsItem): void {
    if (index >= 0 && index < this.dataArray.length) {
      this.dataArray[index] = data;
      this.notifyDataChange(index);
    }
  }

  public deleteItem(index: number): void {
    if (index >= 0 && index < this.dataArray.length) {
      this.dataArray.splice(index, 1);
      this.notifyDataDelete(index);
    }
  }
}
